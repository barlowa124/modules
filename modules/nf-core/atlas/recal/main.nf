// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ATLAS_RECAL {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/be/bea4b4fd5e9af4a288ab7d9d02c088cf230c023627b191f473106fc5bff639a4/data'
        : 'community.wave.seqera.io/library/atlas:2.0.5--386a866e40c45b2b'}"

    input:
    tuple val(meta), path(bam), path(bai), path(empiric), path(readgroups)
    path(alleles)
    path(invariant_sites)

    output:
    tuple val(meta), path("*.txt"), emit:recal_patterns
    tuple val("${task.process}"), val('atlas'), eval('((atlas 2>&1) | grep Atlas | head -n 1 | sed -e \'s/^[ \t]*Atlas //\')'), emit: versions_atlas, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args   = task.ext.args   ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"

    def PMD        = empiric         ? "pmdFile=${empiric}"           : ""
    def ALLELES    = alleles         ? "alleleFile=${alleles}"        : ""
    def INVARIANTS = invariant_sites ? "window=${invariant_sites}"    : ""
    def READGROUPS = readgroups      ? "poolReadGroups=${readgroups}" : ""

    """
    atlas \\
        task=recal \\
        bam=${bam} \\
        ${PMD} \\
        ${READGROUPS} \\
        ${ALLELES} \\
        ${INVARIANTS} \\
        out=${prefix} \\
        ${args}

    """
}
