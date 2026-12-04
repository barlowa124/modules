// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GALAH {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/f4/f4f21759a756b94dc6e98a95e8c4b3fba6e9184d13a2472d240b71b28f35ba5a/data'
        : 'community.wave.seqera.io/library/galah:0.8.0--73c4e6f51eca4d93'}"

    input:
    tuple val(meta), path(bins), path(qc_table), val(qc_format)

    output:
    tuple val(meta), path("*.tsv")      , emit: tsv
    tuple val(meta), path("${prefix}/*"), emit: dereplicated_bins
    tuple val("${task.process}"), val('galah'), eval('galah --version | sed "s/galah //"'), emit: versions_galah, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    def qc_input = ""
    if(qc_format == "checkm2") {
        qc_input = "--checkm2-quality-report ${qc_table}"
    } else if(qc_format == "checkm") {
        qc_input = "--checkm-tab-table ${qc_table}"
    } else if(qc_format == "genome-info") {
        qc_input = "--genome-info ${qc_table}"
    }
    """
    galah cluster \\
        --threads ${task.cpus} \\
        --genome-fasta-files ${bins} \\
        ${qc_input} \\
        --output-cluster-definition ${prefix}.tsv \\
        --output-representative-fasta-directory ${prefix} \\
        ${args}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    mkdir ${prefix}/
    touch ${prefix}/test.fa
    touch ${prefix}.tsv
    """
}
