// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process CRABS_INSILICOPCR {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/7b/7b646a7dccf5d4ca8972fec1820574d9d22543a304f101fa1c73bd777756bb3c/data'
        : 'community.wave.seqera.io/library/crabs:1.14.0--9c87d45501511e06'}"

    input:
    tuple val(meta), path(crabsdb)

    output:
    tuple val(meta), path("${prefix}.txt"), emit: txt
    tuple val("${task.process}"), val('crabs'), eval("crabs --help 2>/dev/null | grep -oE 'v[0-9.]+' | cut -c2-"), emit: versions_crabs, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args   ?: ''
    prefix   = task.ext.prefix ?: "${meta.id}.insilicopcr"
    """
    crabs --in-silico-pcr \\
        --input ${crabsdb} \\
        --output ${prefix}.txt \\
        --threads ${task.cpus} \\
        ${args}
    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}.insilicopcr"
    """
    touch ${prefix}.txt
    """
}
