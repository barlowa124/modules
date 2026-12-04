// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PASTY {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/8b/8bf054faec2764da2a4b79a5c5f0841645ef5b8f655d70137fb5b550d16d1a03/data'
        : 'community.wave.seqera.io/library/pasty:2.2.1--62b032b25bbd6f23'}"

    input:
    tuple val(meta), path(fasta)

    output:
    tuple val(meta), path("${prefix}.tsv")        , emit: tsv
    tuple val(meta), path("${prefix}.blastn.tsv") , emit: blast
    tuple val(meta), path("${prefix}.details.tsv"), emit: details
    tuple val("${task.process}"), val('pasty'), eval("pasty --version 2>&1 | sed 's/^.*pasty, version //;'"), topic: versions, emit: versions_pasty

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    pasty \\
        ${args} \\
        --prefix ${prefix} \\
        --assembly ${fasta}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.tsv
    touch ${prefix}.blastn.tsv
    touch ${prefix}.details.tsv
    """
}
