// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PHARMCAT_PHENOTYPER {
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/28/288fcfc0c0d13c45d42a63c87df56ff211fd4e7a94b1c363576edeeb2fa26184/data'
        : 'community.wave.seqera.io/library/pharmcat3:3.4.0--39f30120fe9843d1'}"

    input:
    tuple val(meta), path(match_json), path(outside_match_tsv)

    output:
    tuple val(meta), path("*.phenotype.json")                                                                   ,   emit: phenotyper_json
    tuple val("${task.process}"), val('pharmcat'), eval("pharmcat --version | cut -f2 -d ' '"), topic: versions ,   emit: versions_pharmcat

    when:
    task.ext.when == null || task.ext.when

    script:
    def args    = task.ext.args     ?: ''
    def prefix  = task.ext.prefix   ?: "${meta.id}.pharmcat"

    def pheno_input         = match_json        ? " --phenotyper-input ${match_json} "                    : ""
    def outside_pheno_input = outside_match_tsv ? " --phenotyper-outside-call-file ${outside_match_tsv} " : ""

    """
    pharmcat \\
        --base-filename ${prefix} \\
        --output-dir . \\
        -phenotyper \\
        ${pheno_input} \\
        ${outside_pheno_input} \\
        ${args}
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}.pharmcat"
    """
    touch ${prefix}.phenotype.json
    """
}
