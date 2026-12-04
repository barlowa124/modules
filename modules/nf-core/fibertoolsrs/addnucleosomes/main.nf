// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process FIBERTOOLSRS_ADDNUCLEOSOMES {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/9c/9cdc426cd9c659b3271aab8a85846bef3c8132172e4b59949054022078adf907/data'
        : 'community.wave.seqera.io/library/fibertools-rs:0.13.1--0ebd039bbcfe450d'}"

    input:
    tuple val(meta), path(bam)

    output:
    tuple val(meta), path("*.bam"), emit: bam
    tuple val("${task.process}"), val('fibertools-rs'), eval("ft --version | sed 's/fibertools-rs v//;s/\\t.*//'"), topic: versions, emit: versions_fibertoolsrs

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}_nucleosomes"
    if ("$bam" == "${prefix}.bam") error "Input and output names are the same, set prefix in module configuration to disambiguate!"

    """
    ft \\
        add-nucleosomes \\
        ${args} \\
        --threads ${task.cpus} \\
        ${bam} \\
        ${prefix}.bam
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}_nucleosomes"
    """
    touch ${prefix}.bam
    """
}
