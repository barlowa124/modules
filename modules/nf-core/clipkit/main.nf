// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process CLIPKIT {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/5c/5c5ad65980ce4f519e73b137994ae2ec9658113f99e13ebbea460fd8a1d0399d/data'
        : 'community.wave.seqera.io/library/clipkit:2.16.2--ba51c5cfa9790c33'}"

    input:
    tuple val(meta), path(aln)
    val out_format
    path auxiliary_file

    output:
    tuple val(meta), path("${prefix}.${out_extension}")            , emit: clipkit
    tuple val(meta), path("${prefix}.${out_extension}.log")        , emit: log
    tuple val(meta), path("${prefix}.${out_extension}.txt")        , emit: metadata
    tuple val(meta), path("${prefix}.${out_extension}.complement") , emit: complementary, optional: true
    tuple val(meta), path("${prefix}.${out_extension}.report.json"), emit: json         , optional: true
    tuple val("${task.process}"), val('clipkit'), eval("clipkit --version 2>&1 | sed 's/clipkit //'"), topic: versions, emit: versions_clipkit

    when:
    task.ext.when == null || task.ext.when

    script:
    def args      = task.ext.args ?: ''
    prefix        = task.ext.prefix ?: "${meta.id}"
    out_extension = out_format ? out_format : "clipkit"
    def aux_flag  = auxiliary_file ? "--auxiliary_file ${auxiliary_file}" : ''
    """
    clipkit \\
        $args \\
        $aux_flag \\
        --threads ${task.cpus} \\
        $aln \\
        --output ${prefix}.${out_extension} \\
        --log \\
        2>&1 | tee ${prefix}.${out_extension}.txt
    """

    stub:
    def args      = task.ext.args ?: ''
    prefix        = task.ext.prefix ?: "${meta.id}"
    out_extension = out_format ? out_format : "clipkit"
    """
    echo $args

    touch ${prefix}.${out_extension}
    touch ${prefix}.${out_extension}.log
    touch ${prefix}.${out_extension}.txt
    ${args.contains('--complement')  ? "touch ${prefix}.${out_extension}.complement"   : ''}
    ${args.contains('--report_json') ? "touch ${prefix}.${out_extension}.report.json"  : ''}
    """
}
