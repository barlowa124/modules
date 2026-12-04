// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GECCO_CONVERT {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/9d/9dc7bc2718303a38a7f2f81abd0d9e5a7984cee3298129da52875d03c8352487/data'
        : 'community.wave.seqera.io/library/gecco:0.11.0--b1a7053f9bbbf8ca'}"

    input:
    tuple val(meta), path(clusters), path(gbk)
    val(mode)
    val(format)

    output:
    tuple val(meta), path("${prefix}/*.gff")        , emit: gff     , optional: true
    tuple val(meta), path("${prefix}/*.region*.gbk"), emit: bigslice, optional: true
    tuple val(meta), path("${prefix}/*.faa")        , emit: faa     , optional: true
    tuple val(meta), path("${prefix}/*.fna")        , emit: fna     , optional: true
    tuple val("${task.process}"), val('gecco'), eval("gecco -V |& sed 's/gecco //'"), emit: versions_gecco, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    gecco \\
        convert \\
        ${args} \\
        --jobs ${task.cpus} \\
        ${mode} \\
        --input-dir ./ \\
        --format ${format} \\
        --output ${prefix}
    """

    stub:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    echo $args

    mkdir ${prefix}
    touch ${prefix}/${prefix}.gff
    """
}
