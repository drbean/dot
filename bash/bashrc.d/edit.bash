# functions, vars etc instantiated in bashrc for prof paper editing

function jasoncclu () { edit -s jasoncclu -f sav -w ed -w vcs ; }
function huichiehli () { edit -s huichiehli -f ideas -w ed -w vcs ; }
function ycliu2318 () { edit -s ycliu2318 -f activation -w ed -w vcs ; }
alias jkliang='edit -s jkliang -f ai -w vcs -w ed'
alias yingchih='edit -s yingchih -f rev-hfr.supp -w vcs -w ed'
alias yschien='edit -s yschien -f comparison -w vcs -w ed'
alias product='edit -s yschien -f comparison -w pandoc -w cygstart -w lftp'
function edit () {
    PATH=/usr/bin:$PATH
    OPTIND=1
    local arg SOURCE REPO FILE SCREEN
    while getopts 's:r:f:w:a' arg
    do
    SESSIONSH=$HOME/dot/screen/edit.sh
    case ${arg} in
        s) SOURCE=${OPTARG};;
        r) REPO=${OPTARG};;
        f) FILE=${OPTARG};;
        w) SCREEN+=( "$HOME/dot/screen/edits/${OPTARG}.sh" ) ;;
        a) SCREEN=( "all" ) ;;
    *) echo "opts: -s -r -f -w -a" ; exit 0 # illegal option
    esac
    done
    cd ~/profedit/$SOURCE
    shift $(( OPTIND - 1 ))
    if [[ $SCREEN == *all* ]] ; then
    SCREEN=( $(ls $HOME/dot/screen/edits/*.sh) )
    fi
    if [[ -f $SESSIONSH ]] ; then rm $SESSIONSH ; fi
    # echo -e '#!\n\n' > $SESSIONSH
    touch $SESSIONSH
    chmod 755 $SESSIONSH
    for s in ${SCREEN[@]} ; do
    echo w=$s
    echo "screen $s" >> $SESSIONSH
    done
    no_prefix=( ${SCREEN[*]##*/} )
    no_suffix=${no_prefix[*]%%.*}
    echo ${no_suffix[*]} $SESSIONSH
    export SCREEN
    screenname=
    for (( i=0; i<${#SCREEN[@]}; i++ )) ; do
        screenname+="${SCREEN[$i]##*/},"
    done
    REPO=${REPO:-'.'}
    F=$HOME/profedit/$SOURCE/$FILE.md
    R1=$(svn log -q -r 1:HEAD --limit 1 $F | sed -nE '2s/^r([[:digit:]]+) .*$/\1/p')
    GIT_R1=$(git log --diff-filter=A -- $FILE.md | sed -nE '1s/^commit ([a-z0-9]*)$/\1/p')
    GIT_HEAD=$(git reflog | sed -nE '1s/^([0-9a-f]*).*$/\1/p')
    R=$(svn info $F | sed -nE '5s/^.*(\^.*$)/\1/p')
    PREV=$(ci 1)
    export SOURCE REPO FILE F R1 GIT_R1 GIT_HEAD R PREV
    screen -S $FILE.${screenname%,} $SESSIONSH
}

# return previous \$FILE,issue log data, commit/ci message parameterized on number before
function log_FILE_data () { n=$1 ; svn log $F | head -n $((4 * $n)) | tail -n 4 ; }
function log_ISSUES_data () { n=$1 ; svn log issues/$FILE.md | head -n $((4 * $n)) | tail -n 4 ; }
function ci () { n=$1 ; log_FILE_data $n | sed -nE '4p' ; }
function r () { n=$1 ; log_FILE_data $n | sed -nE '2s/^r([[:digit:]]+) .*$/\1/p' ; }

function svn_git_ize () {
    
# from edits/vcs.rc

# echo contact details > ~/profedit/\$SOURCE/svn-commit.tmp
# may not work: "goo svn no repository root in target arguments"
# svn mkdir file:///srv/svn/esprimo/edit/branch/\$SOURCE -F svn-commit.tmp
# echo their_\$FILE_filename.docx > ~/profedit/\$SOURCE/svn-commit.tmp
##cd ~/profedit/$SOURCE
# mkdir ~/profedit/orig_$SOURCE
##mv * .* ~/profedit/orig_$SOURCE
##mv ~/profedit/orig_$SOURCE/$FILE.md ~/profedit/$SOURCE
##svn import file:///srv/svn/esprimo/edit/branch/$SOURCE -F svn-commit.tmp
svn checkout file:///srv/svn/esprimo/edit/branch/$SOURCE --force
svn mkdir issues
touch issues/$FILE.md
svn add . issues
svn ci -F svn-commit.tmp

# man git-init

cd ~/profedit/$SOURCE
mv {*,.*} ~/profedit/orig_$SOURCE
mv ~/profedit/orig_$SOURCE/$FILE.md ~/profedit/$SOURCE
git init
git add .
git commit -F svn-commit.tmp
git remote add origin https://github.com/drbean/edit
git push --set-upstream origin master
git branch -a
mv ~/profedit/orig_$SOURCE/{*,.*} ~/profedit/$SOURCE
# bind J eval 'stuff "# svn ci $F -m "' 'paste q' "stuff \"${PREV}\"" 'paste q' "activity \"^G last svn log message\""
for v in svn git ; do $v add $FILE.md issues/$FILE.md ; done
echo -e '\nsvn: '; svn st -q $FILE.md issues/$FILE.md
echo -e '\nand\n'
echo -n 'git: '
git status $FILE.md issues.md | sed -nE '/modified|branch/p'
}

function markdown2docx () {
    local arg FILE
    while getopts 's:f:' arg
    do
    case ${arg} in
        f) FILE=${OPTARG};;
    *) echo "opts: -f" ; exit 0 # illegal option
    esac
    done
    pandoc -o $FILE.docx --reference-doc=./$FILE.docx $FILE.md ;
}
function package_product () {

    pandoc -o issues/$FILE.docx --reference-doc=./$FILE.docx issues/$FILE.md
    MINE=my_$FILE; pandoc -o $MINE.docx --reference-doc=./$FILE.docx $FILE.md
    cp {orig,their}_$FILE.docx
    md5s
    cygstart $MINE.docx
    cygstart their_$FILE.docx
    cygstart issues/$FILE.docx
}
function md5s () { md5sum {,orig_,their_,my_}$FILE.docx ; }

function diff_file_generator () {
    vimdiff <(svn cat -r $R1 $F) <(svn cat $F)
    git diff --word-diff $GIT_R1 $GIT_HEAD $F
    if [[ ! -d media/diff/$FILE  ]] ; then mkdir --parents media/diff/$FILE ; fi
}

# rev-FILE png in media/diff/FILE#rev-
function generate_png_log () {

    PNG=$(ls $W/Pictures/mintty/$(date -I)*)
    magick $PNG -append media/diff/${FILE#rev-}/chargitdiff.png
    cygstart media/diff/${FILE#rev-}/chargitdiff.png
}

function download_docx () {
    local arg SOURCE FILE
    while getopts 's:f:' arg
    do
    case ${arg} in
        s) SOURCE=${OPTARG};;
        f) FILE=${OPTARG};;
    *) echo "opts: -s -f" ; exit 0 # illegal option
    esac
    done
    lftp -c "open sftp://drbean@freeshell.org && cd edit/$SOURCE && get $FILE.docx"
    cp {,orig_}$FILE.docx
}
function docx2markdown () {
    pandoc -o $FILE.reference.docx --print-default-data-file reference.docx
    pandoc -o orig_$FILE.md --from=docx+styles --to=markdown-link_attributes --extract-media=./ $FILE.docx
    cp {orig_,}$FILE.md
}
function upload_product () {
    cd ~/profedit/$SOURCE
    docx_upload
    png_upload
}
function docx_upload () {
    lftp -c "open sftp://drbean@freeshell.org && cd edit/$SOURCE && mput their_$FILE.docx && put issues/$FILE.docx -o issues.docx && put issues/$FILE.md -o issues.txt"
}
function png_upload () {
    lftp -c "open sftp://drbean@freeshell.org && lcd media/diff/${FILE#rev-}/ && cd edit/$SOURCE && mput diffchar.png gitdiff.png"
}

export edit ci package_product upload_product log_FILE_data log_ISSUES_dat

case "$1" in
    "") ;;
    # edit.bash
    huichiehli) "$@"; exit;;
    jasoncclu) "$@"; exit;;
    edit) "$@"; exit;;
    log_FILE_data) "$@"; exit;;
    log_ISSUES_data) "$@"; exit;;
esac

# vim: set ts=4 sts=4 sw=4 et:
