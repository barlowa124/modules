// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GAMMA_GAMMA {
    tag "$meta.id"
    label 'process_low'

    // WARN: Version information not provided by tool on CLI. Please update version string below when bumping container versions.
    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/6b/6b2d4b6fc3c7ee82de192f92d7f3847058a9bc5db01ee64f789cb1083182282c/data'
        : 'community.wave.seqera.io/library/gamma:2.2--11d31110dc41b713'}"

    input:
    tuple val(meta), path(fasta)
    path(db)

    output:
    tuple val(meta), path("*.gamma")                      , emit: gamma
    tuple val(meta), path("*.psl")                        , emit: psl
    tuple val(meta), path("*.gff")  , optional:true       , emit: gff
    tuple val(meta), path("*.fasta"), optional:true       , emit: fasta
    // WARN: Version information not provided by tool on CLI. Please update this string when bumping container versions.
    tuple val("${task.process}"), val('gamma'), val("2.1"), emit: versions_gamma, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    if [[ ${fasta} == *.gz ]]
    then
        FNAME=\$(basename ${fasta} .gz)
        gunzip -f ${fasta}
        GAMMA.py \\
        ${args} \\
        "\${FNAME}" \\
        ${db} \\
        ${prefix}
    else
        GAMMA.py \\
        ${args} \\
        ${fasta} \\
        ${db} \\
        ${prefix}
    fi
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.gamma
    touch ${prefix}.psl
    touch ${prefix}.gff
    touch ${prefix}.fasta
    """
}
