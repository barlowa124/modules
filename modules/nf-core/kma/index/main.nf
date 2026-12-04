// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process KMA_INDEX {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/30/3047b3934ff6d2f17d4fb91e74d934ef87239b9ea82db496f72dc2eeabfc8018/data'
        : 'community.wave.seqera.io/library/kma:1.7.1--bfc1609fad1b07c2'}"

    input:
    tuple val(meta), path(fasta)

    output:
    tuple val(meta), path("kmaindex"), emit: index
    tuple val("${task.process}"), val('kma'), eval('kma_index -v 2>&1 | sed "s/^KMA_index-//"'), emit: versions_kma, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def prefix  = task.ext.prefix ?: "${fasta.baseName}"
    def args    = task.ext.args ?: ''
    """
    mkdir kmaindex
    kma \\
        index \\
        -i ${fasta} \\
        -o kmaindex/${prefix} \\
        $args

    """

    stub:
    def prefix  = task.ext.prefix ?: "${fasta.baseName}"
    """
    mkdir kmaindex

    touch kmaindex/${prefix}.comp.b
    touch kmaindex/${prefix}.length.b
    touch kmaindex/${prefix}.name
    touch kmaindex/${prefix}.seq.b
    """
}
