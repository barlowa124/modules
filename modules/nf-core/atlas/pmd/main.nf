// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ATLAS_PMD {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/be/bea4b4fd5e9af4a288ab7d9d02c088cf230c023627b191f473106fc5bff639a4/data'
        : 'community.wave.seqera.io/library/atlas:2.0.5--386a866e40c45b2b'}"

    input:
    tuple val(meta), path(bam), path(bai), path(pool_rg_txt)
    path(fasta)
    path(fai)

    output:
    tuple val(meta), path("*_PMD_input_Empiric.txt")    , emit: empiric
    tuple val(meta), path("*_PMD_input_Exponential.txt"), emit: exponential
    tuple val(meta), path("*_PMD_Table_counts.txt")     , emit: counts
    tuple val(meta), path("*_PMD_Table.txt")            , emit: table
    tuple val("${task.process}"), val('atlas'), eval('atlas | sed -e "2!d;s/.*Atlas //"'), emit: versions_atlas, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args    = task.ext.args   ?: ''
    def pool_rg_txt_cmd = pool_rg_txt ? "poolReadGroups=${pool_rg_txt}" : ""
    """
    atlas \\
        ${pool_rg_txt_cmd} \\
        task=PMD \\
        bam=${bam} \\
        fasta=${fasta} \\
        ${args}
    """
}
