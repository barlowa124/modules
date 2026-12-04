// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PHARMCAT_MATCHER {
    tag "${meta.id}"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/28/288fcfc0c0d13c45d42a63c87df56ff211fd4e7a94b1c363576edeeb2fa26184/data'
        : 'community.wave.seqera.io/library/pharmcat3:3.4.0--39f30120fe9843d1'}"

    input:
    tuple val(meta), path(vcf), path(index)
    val genes

    output:
    tuple val(meta), path("*.match.json")                                                                       ,   emit: matcher_json
    tuple val(meta), path("*.match.html")                                                     , optional: true  ,   emit: matcher_html
    tuple val("${task.process}"), val('pharmcat'), eval("pharmcat --version | cut -f2 -d ' '"), topic: versions ,   emit: versions_pharmcat

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}.pharmcat"

    // Genes lists
    def genes_join = genes instanceof List ? genes.collect().join(',') : null
    def genes_cmd  = genes_join ? "--genes ${genes_join}" : ""

    """
    pharmcat \\
        -vcf ${vcf} \\
        --base-filename ${prefix} \\
        --output-dir . \\
        -matcher \\
        --samples ${meta.id} \\
        ${args} \\
        ${genes_cmd}
    """

    stub:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}.pharmcat"
    """
    echo ${args} >/dev/null

    touch ${prefix}.match.json
    touch ${prefix}.match.html
    """
}
