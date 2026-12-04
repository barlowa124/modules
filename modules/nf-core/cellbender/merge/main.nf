// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process CELLBENDER_MERGE {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/6f/6f820bb08bb2cb7c9d59c75bf614bd7c58b4bf1b3f27df34431ec704b76705d3/data'
        : 'community.wave.seqera.io/library/cellbender_python_webcolors:0d4cbb5363941f7c'}"

    input:
    tuple val(meta), path(filtered), path(unfiltered), path(cellbender_h5)
    val(output_layer_name)

    output:
    tuple val(meta), path("${prefix}.h5ad"), emit: h5ad
    path "versions.yml"                    , emit: versions_cellbender, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    prefix = task.ext.prefix ?: "${meta.id}"
    output_layer = output_layer_name ?: "cellbender"

    """
    echo ${output_layer}
    """

    template 'merge.py'

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch "${prefix}.h5ad"

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        python: \$(python3 -c 'import platform; print(platform.python_version())')
        cellbender: \$(cellbender --version)
    END_VERSIONS
    """
}
