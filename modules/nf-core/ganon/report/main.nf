// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GANON_REPORT {
    tag "${meta.id}"
    label 'process_single'
    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/38/38e2a18d22473b6067aa5d2852fc8414633fc570e2e7a6bacb1e49aab0433cbd/data'
        : 'community.wave.seqera.io/library/ganon:2.6.0--46cd4a85591e18a0'}"

    input:
    tuple val(meta), path(rep)
    path db

    output:
    tuple val(meta), path("*.tre"), emit: tre
    tuple val("${task.process}"), val('ganon'), eval("ganon --version 2>1 | sed 's/.*ganon //g'"), emit: versions_ganon, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"

    """
    dbprefix=\$(find -L . -name '*.*ibf' | sed 's/\\.h\\?ibf\$//')

    ganon \\
        report \\
        --input ${rep} \\
        --output-prefix ${prefix} \\
        --db-prefix \${dbprefix%%.*ibf} \\
        ${args}

    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"

    """
    touch ${prefix}.tre

    """
}
