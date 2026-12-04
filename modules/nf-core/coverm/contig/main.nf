// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process COVERM_CONTIG {
    tag "${meta.id}"
    label "process_medium"

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/28/28a5aded86fb6992a360a8d816dfe3bda6ac2bca45678508cba5eab816f0f477/data'
        : 'community.wave.seqera.io/library/coverm:0.8.0--c979c5e768005601'}"

    input:
    tuple val(meta), path(input)
    tuple val(meta2), path(reference)
    val bam_input
    val interleaved
    val enable_bam_output

    output:
    tuple val(meta), path('*.depth.tsv'), emit: coverage
    tuple val(meta), path('*.bam')      , emit: bam, optional: true
    tuple val("${task.process}"), val('coverm'), eval('coverm --version | sed "s/coverm //"'), emit: versions_coverm, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args           = task.ext.args ?: ""
    def prefix         = task.ext.prefix ?: "${meta.id}"
    def fastq_input    = meta.single_end ? "--single" : interleaved ? "--interleaved" : "--coupled"
    def input_type     = bam_input ? "--bam-files" : "${fastq_input}"

    def reference_str  = bam_input ? "" : "--reference ${reference}"
    def bam_output_str = enable_bam_output ? "--bam-file-cache-directory _bam_cache/" : ""
    """
    TMPDIR=.

    coverm contig \\
        --threads ${task.cpus} \\
        ${input_type} ${input} \\
        ${reference_str} \\
        ${bam_output_str} \\
        ${args} \\
        --output-file ${prefix}.depth.tsv

    mv _bam_cache/*.bam . || true
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.depth.tsv
    touch ${prefix}.bam
    """
}
