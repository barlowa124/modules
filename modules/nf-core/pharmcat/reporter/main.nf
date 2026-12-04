// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PHARMCAT_REPORTER {
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/28/288fcfc0c0d13c45d42a63c87df56ff211fd4e7a94b1c363576edeeb2fa26184/data'
        : 'community.wave.seqera.io/library/pharmcat3:3.4.0--39f30120fe9843d1'}"

    input:
    tuple val(meta), path(phenotypes)

    output:
    tuple val(meta), path("*.report.json")                                                    , optional: true  ,   emit: report_json
    tuple val(meta), path("*.report.html")                                                    , optional: true  ,   emit: report_html
    tuple val(meta), path("*.report.tsv")                                                     , optional: true  ,   emit: report_tsv
    tuple val("${task.process}"), val('pharmcat'), eval("pharmcat --version | cut -f2 -d ' '"), topic: versions ,   emit: versions_pharmcat

    when:
    task.ext.when == null || task.ext.when

    script:
    def args    = task.ext.args     ?: ''
    def prefix  = task.ext.prefix   ?: "${meta.id}.pharmcat"

    """
    pharmcat \\
        -reporter \\
        --reporter-input ${phenotypes} \\
        --base-filename ${prefix} \\
        --output-dir . \\
        ${args}
    """

    stub:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}.pharmcat"
    """
    echo ${args} >/dev/null

    touch ${prefix}.report.json
    touch ${prefix}.report.html
    touch ${prefix}.report.tsv
    """
}
