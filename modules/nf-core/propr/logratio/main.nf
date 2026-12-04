// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PROPR_LOGRATIO {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/c5/c50489f9bc0f1b62a2d0a40757720d8b6a23135b27d9672b5c83cef251f8d847/data'
        : 'community.wave.seqera.io/library/r-base_r-propr_r-rcpp:51b2d69bcc8cdb61'}"

    input:
    tuple val(meta), path(count)

    output:
    tuple val(meta), path("*.logratio.tsv")     , emit: logratio
    tuple val(meta), path("*.R_sessionInfo.log"), emit: session_info
    path "versions.yml"                         , emit: versions, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    template 'logratio.R'

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.logratio.tsv
    touch ${prefix}.R_sessionInfo.log

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        r-base: \$(Rscript -e "cat(strsplit(R.version[['version.string']], ' ')[[1]][3])")
        r-propr: \$(Rscript -e "library('propr'); cat(as.character(packageVersion('propr')))")
    END_VERSIONS
    """
}
