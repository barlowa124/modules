// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process VARIANTEXTRACTOR {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/6c/6c9ce7fd7b309a0f898582878e6c31b8e5cf420451eb98136c7c369998d9e425/data'
        : 'community.wave.seqera.io/library/variant-extractor:5.2.0--46214c441b9283d8'}"

    input:
    tuple val(meta), path(vcf)

    output:
    tuple val(meta), path("*.vcf"), emit: vcf
    path "versions.yml"           , emit: versions_variantextractor, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    prefix       = task.ext.prefix ?: "${meta.id}"
    pass_only    = task.ext.args?.contains('--pass-only')       ? 'True'  : 'False'
    ensure_pairs = task.ext.args?.contains('--no-ensure-pairs') ? 'False' : 'True'

    """
    echo ${pass_only}
    echo ${ensure_pairs}
    """

    template 'variantextractor.py'

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.extracted.vcf
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        variant-extractor: \$(python3 -c 'import variant_extractor; print(variant_extractor.__version__)')
    END_VERSIONS
    """
}
