// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process MELON {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/69/6997bb3d1f4845662d324124bc2214294d173ba083c092063709ec3bc6887312/data'
        : 'community.wave.seqera.io/library/diamond_melon:28ee212ec35db673'}"

    input:
    tuple val(meta), path(reads)
    path(database)
    path(k2_db)

    output:
    tuple val(meta), path("${prefix}/*.tsv") , emit: tsv_output
    tuple val(meta), path("${prefix}/*.json"), emit: json_output
    tuple val(meta), path("${prefix}.log")   , emit: log
    tuple val("${task.process}"), val("melon"), eval("melon -v"), emit: versions_melon, topic: versions
    tuple val("${task.process}"), val("diamond"), eval("diamond version | sed 's/.* version //'"), emit: versions_diamond, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix   = task.ext.prefix ?: "${meta.id}"
    def k2_db_arg = k2_db ? "--db-kraken ${k2_db}" : ''
    """
    melon \\
        ${reads} \\
        --db ${database} \\
        --output ${prefix} \\
        --threads ${task.cpus} \\
        ${k2_db_arg} \\
        ${args} \\
        2>| >(tee ${prefix}.log >&2)
    """

    stub:
    prefix   = task.ext.prefix ?: "${meta.id}"
    """
    mkdir -p ${prefix}
    touch ${prefix}/${prefix}.tsv
    touch ${prefix}/${prefix}.json
    touch ${prefix}.log
    """
}
