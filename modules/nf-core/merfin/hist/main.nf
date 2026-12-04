// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process MERFIN_HIST {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/da/da271501d92a2e9d36dae52007f3ea4c35dc4e1177bb10892bdf76f176e454b2/data'
        : 'community.wave.seqera.io/library/merfin:1.1--1219e8485f43f3d7'}"

    input:
    tuple val(meta), path(fasta_assembly)   // Required Input -sequence files can be FASTA or FASTQ; uncompressed, gz compressed.
    tuple val(meta2), path(meryl_db_reads)  // Required readmers (raw reads meryl db). As it comes from another tool, it might be relevant to maintain the meta.
    path(lookup_table)                      // Optional input vector of probabilities (obtained by genomescope2 with parameter --fitted_hist).
    path(seqmers)                           // Optional input for pre-built sequence meryl db (-seqmers).
    val(peak)                               // Required input to hard set copy 1 and infer multiplicity to copy number.

    output:
    tuple val(meta), path("*.hist")           , emit: hist
    tuple val(meta), path("*.hist.stderr.log"), emit: log_stderr
    tuple val("${task.process}"), val("merfin"), eval("merfin --version |& sed 's/merfin //'"), emit: versions_merfin, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args                    = task.ext.args ?: ''
    def prefix                  = task.ext.prefix ?: "${meta.id}"
    def optional_lookup_table   = lookup_table ? "-prob ${lookup_table}" : ""
    def optional_seqmers        = seqmers ? "-seqmers ${seqmers}" : ""
    def mem_adjust              = "${task.memory}".replaceAll(' ', '')  // Memory parameter - essential to avoid crash
    """
    merfin -hist \\
        -threads ${task.cpus} \\
        -memory ${mem_adjust} \\
        ${args} \\
        -sequence ${fasta_assembly} \\
        -readmers ${meryl_db_reads} \\
        -peak ${peak} \\
        ${optional_lookup_table} \\
        ${optional_seqmers} \\
        -output ${prefix}.hist \\
        2>| >( tee ${prefix}.hist.stderr.log )
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.hist
    touch ${prefix}.hist.stderr.log
    """
}
