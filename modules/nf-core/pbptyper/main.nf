// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PBPTYPER {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/85/854a19e36c3678508878cbd77e300bcf5eb5a57d4d32a511bcc57f95e63a786e/data'
        : 'community.wave.seqera.io/library/pbptyper:2.0.0--1e82d05c04019c96'}"

    input:
    tuple val(meta), path(fasta)
    path(db)

    output:
    tuple val(meta), path("${prefix}.tsv"), emit: tsv
    tuple val(meta), path("*.tblastn.tsv"), emit: blast
    tuple val("${task.process}"), val('pbptyper'), eval("pbptyper --version 2>&1 | sed 's/^.*pbptyper, version //;'"), topic: versions, emit: versions_pbptyper

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def db_args = db ? "--db ${db}" : ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    pbptyper \\
        ${db_args} \\
        ${args} \\
        --prefix ${prefix} \\
        --assembly ${fasta}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.tsv
    touch ${prefix}-1A.tblastn.tsv
    touch ${prefix}-2B.tblastn.tsv
    touch ${prefix}-2X.tblastn.tsv
    """
}
