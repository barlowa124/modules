// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GGET_GGET {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/7e/7e1c0c1eea14077504b586a17e82a0ebd89a8bc2b545a398b183c10823775554/data'
        : 'community.wave.seqera.io/library/gget:0.30.6--771d79243ae470de'}"

    input:
    tuple val(meta), path(files)

    output:
    tuple val(meta), path("*[!${prefix}.${extension}]*"), emit: files , optional: true
    tuple val(meta), path("${prefix}.${extension}")     , emit: output, optional: true
    tuple val("${task.process}"), val('gget'), eval("gget --version |& sed 's/gget version: //'"), topic: versions, emit: versions_gget

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def inputs = files ?: ""
    prefix = task.ext.prefix ?: "${meta.id}"
    extension = args.startsWith("pdb")  ? "pdb" :
                args.contains("-csv")   ? "csv" :
                "json"
    """
    export MPLCONFIGDIR=\$PWD/.tmp
    gget \\
        $args \\
        -o ${prefix}.${extension} \\
        $inputs
    """

    stub:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"
    extension = args.startsWith("pdb")  ? "pdb" :
                args.contains("-csv")   ? "csv" :
                "json"
    """
    export MPLCONFIGDIR=\$PWD/.tmp    #included in stub to stop errors in the version string
    touch ${prefix}.${extension}
    """
}
