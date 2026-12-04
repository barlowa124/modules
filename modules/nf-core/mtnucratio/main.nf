// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process MTNUCRATIO {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/e2/e242f7c0d6a1a8e661bfeda32111d8d17a8e37c68984fc881d439442aa2bcb46/data'
        : 'community.wave.seqera.io/library/mtnucratio_python_setuptools:c8eeed9fdb9792a2'}"

    input:
    tuple val(meta), path(bam)
    val(mt_id)

    output:
    tuple val(meta), path("*.mtnucratio"), emit: mtnucratio
    tuple val(meta), path("*.json")      , emit: json
    tuple val("${task.process}"), val('mtnucratio'), eval("mtnucratio --version 2>&1 | sed -n 's/Version: //p'"), emit: versions_mtnucratio, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    """
    mtnucratio \\
        ${args} \\
        ${bam} \\
        ${mt_id}
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.mtnucratio
    touch ${prefix}.json
    """
}
