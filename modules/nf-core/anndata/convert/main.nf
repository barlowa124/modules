// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ANNDATA_CONVERT {
    tag "${meta.id}"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/cb/cb6b2f48c897d2739d3cdadfdf337d1a1361749b066ae8cd8c9e1e4432b19324/data'
        : 'community.wave.seqera.io/library/bioconductor-anndatar_bioconductor-rhdf5_bioconductor-singlecellexperiment_r-seurat:6286b5de9909dc4f'}"

    input:
    tuple val(meta), path(h5ad)

    output:
    tuple val(meta), path("${prefix}.seurat.rds"), emit: seurat
    tuple val(meta), path("${prefix}.sce.rds"), emit: sce
    path "versions.yml", emit: versions, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    prefix = task.ext.prefix ?: meta.id
    template 'convert.R'

    stub:
    prefix = task.ext.prefix ?: meta.id
    """
    touch ${prefix}.seurat.rds
    touch ${prefix}.sce.rds
    touch versions.yml
    """
}
