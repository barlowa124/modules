// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GANON_BUILDCUSTOM {
    tag "${meta.id}"
    label 'process_high'
    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/38/38e2a18d22473b6067aa5d2852fc8414633fc570e2e7a6bacb1e49aab0433cbd/data'
        : 'community.wave.seqera.io/library/ganon:2.6.0--46cd4a85591e18a0'}"

    input:
    tuple val(meta), path(input)
    path input_tsv
    path taxonomy_files
    path genome_size_files

    output:
    tuple val(meta), path("*.{hibf,ibf,tax}"), emit: db
    tuple val(meta), path("*.info.tsv"), emit: info, optional: true
    tuple val("${task.process}"), val('ganon'), eval("ganon --version 2>1 | sed 's/.*ganon //g'"), emit: versions_ganon, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def input_cmd = input_tsv ? "--input-file ${input_tsv}" : "--input ${input}"
    def taxonomy_args = taxonomy_files ? "--taxonomy-files ${taxonomy_files}" : ""
    def genome_size_args = genome_size_files ? "--genome-size-files ${genome_size_files}" : ""
    """
    ganon \\
        build-custom \\
        --threads ${task.cpus} \\
        ${input_cmd} \\
        --db-prefix ${prefix} \\
        ${taxonomy_args} \\
        ${genome_size_args} \\
        ${args}

    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.hibf
    touch ${prefix}.tax
    touch ${prefix}.info.tsv

    """
}
