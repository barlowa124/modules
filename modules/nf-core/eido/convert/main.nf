// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process EIDO_CONVERT {
    tag "$samplesheet"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/06/06e55b037ea34ddbb504aae2bb5de9d9e147c36e764fcd362ecf4963db373a1e/data'
        : 'community.wave.seqera.io/library/eido_peppy:5f25d4b4ac04c7f1'}"

    input:
    path samplesheet
    val format

    output:
    path "${prefix}.${format}", emit: samplesheet_converted
    tuple val("${task.process}"), val("eido"), eval("eido --version 2>&1 | sed 's/^.*eido //;s/ .*//'"), topic: versions, emit: versions_eido

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "samplesheet_converted"
    """
    eido \\
        convert \\
        -f $format \\
        $samplesheet \\
        $args \\
        -p samples=${prefix}.${format}
    """

    stub:
    prefix = task.ext.prefix ?: "samplesheet_converted"
    """
    touch ${prefix}.${format}
    """
}
