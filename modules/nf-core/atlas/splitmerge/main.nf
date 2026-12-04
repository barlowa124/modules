// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ATLAS_SPLITMERGE {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/be/bea4b4fd5e9af4a288ab7d9d02c088cf230c023627b191f473106fc5bff639a4/data'
        : 'community.wave.seqera.io/library/atlas:2.0.5--386a866e40c45b2b'}"

    input:
    tuple val(meta), path(bam), path(bai), path(read_group_settings), path(blacklist)

    output:
    tuple val(meta), path("*_mergedReads.bam"), emit: bam
    tuple val(meta), path("*.txt.gz")         , emit: txt
    tuple val("${task.process}"), val('atlas'), eval("atlas | sed -e '2!d;s/.*Atlas //'"), emit: versions_atlas, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def optional = blacklist ? 'blacklist=${blacklist}' : ''
    def args     = task.ext.args   ?: ''
    """
    atlas \\
        task=splitMerge bam=${bam} \\
        readGroupSettings=${read_group_settings}\\
        ${optional} \\
        ${args}
    """
}
