| externalAddressMethodsToPatch |

EpMonitor current disable.

{ 'BaselineOfBeacon' . 'Beacon-Core-Tests'. 'Beacon-Core' } do: [ :each | each asPackage removeFromSystem ].

Iceberg enableMetacelloIntegration: false.

NonInteractiveTranscript stdout
    nextPutAll: 'Patching Pharo Base image...';
    cr.

SmalltalkImage compile: 'repositoriesLocation
	^ IceLibgitRepository repositoriesLocation' 
		classified: 'accessing'.

SystemVersion current major = 14 
	ifTrue: [ 
		Object 
			compile: 'fastForPharo14: pharo14Block forPharo13: pharo13Block forPharo12: pharo12Block 
	^ pharo14Block value' 
			classified: 'gt-extension'. ].

SystemVersion current major = 13 
	ifTrue: [
		Object 
			compile: 'fastForPharo14: pharo14Block forPharo13: pharo13Block forPharo12: pharo12Block 
	^ pharo13Block value' 
			classified: 'gt-extension'. ].

SystemVersion current major = 12 
	ifTrue: [ 
		Object 
			compile: 'fastForPharo14: pharo14Block forPharo13: pharo13Block forPharo12: pharo12Block 
	^ pharo12Block value' 
			classified: 'gt-extension'. ].

((SystemVersion current major < 12) or: [SystemVersion current major > 14 ])	
	ifTrue: [
		Object 
			compile: 'fastForPharo14: pharo14Block forPharo13: pharo13Block forPharo12: pharo12Block 
	Error signal: ''Unsuported version'' ' 
			classified: 'gt-extension'. ].

externalAddressMethodsToPatch := #(
    boolean8AtOffset: boolean8AtOffset:put:
    char8AtOffset: char8AtOffset:put:
    char16AtOffset: char16AtOffset:put:
    char32AtOffset: char32AtOffset:put:
    int8AtOffset: int8AtOffset:put:
    int16AtOffset: int16AtOffset:put:
    int32AtOffset: int32AtOffset:put:
    int64AtOffset: int64AtOffset:put:
    uint8AtOffset: uint8AtOffset:put:
    uint16AtOffset: uint16AtOffset:put:
    uint32AtOffset: uint32AtOffset:put:
    uint64AtOffset: uint64AtOffset:put:).

externalAddressMethodsToPatch do: [ :each |
	(RBRemovePragmaTransformation
		pragma: '<primitive: nil>'
		inMethod: each
		inClass: #ExternalAddress) execute.
		
	(RBAddPragmaTransformation
		pragma: '<gtPharoPatch: #Pharo>'
		inMethod: each
		inClass: #ExternalAddress) execute  ].

RBRefactoryChange addInstVarNamed: 'attributes'.

FFIEnumeration compile: '
hash
	^ value hash'.

Object compile:
'asOrderedCollection
	<gtPharoPatch: #Pharo>

	^ OrderedCollection with: self'
classified: 'gt-pharo-patch'.

Metaclass compile:
'classVariableNamed: aString ifAbsent: absentBlock
	<gtPharoPatch: #Pharo>
	"Answer the Class Variable"

	^ self instanceSide
		ifNil: absentBlock
		ifNotNil: [ :class | class classVariableNamed: aString ifAbsent: absentBlock ]'
classified: 'gt-pharo-patch'.

SystemVersion current major >= 12 ifTrue: [ 

String compile: 'asClass
	<gtPharoPatch: #Pharo12>
	"returns a global class with my name"
	^ self asClassInEnvironment: Smalltalk globals'
classified: 'gt-pharo-patch'.

CompiledMethod compile: 'basicAsMCMethodDefinition
	<gtPharoPatch: #Pharo12>

	^ MCMethodDefinition
		  className: self methodClass instanceSide name
		  classIsMeta: self isClassSide
		  selector: self selector
		  category: self protocolName
		  timeStamp: '''' "self stamp"
		  source: self sourceCode'
classified: 'gt-pharo-patch'.

].

OCParser compile: 'parseKeywordMessageWith: node 
	<gtPharoPatch: #Pharo>

	| args isKeyword keywordsStartPositions selector selectorStream |
	args := OrderedCollection new: 3.
	keywordsStartPositions := OrderedCollection new: 3.
	selectorStream := WriteStream on: String new.
	isKeyword := false.
	[currentToken isKeyword] whileTrue: 
			[keywordsStartPositions add: currentToken start.
			selectorStream nextPutAll: currentToken value.
			self step.
			args add: self parseBinaryMessage.
			isKeyword := true].
	^isKeyword
		ifTrue: 
			[selector := self selectorNodeClass value: selectorStream contents asSymbol.
			selector keywordPositions: keywordsStartPositions.
			self messageNodeClass 
				receiver: node
				selector: selector
				keywordsPositions: keywordsStartPositions
				arguments: args]
		ifFalse: [node]'
classified: 'gt-pharo-patch'.

ExternalData compile:
'readStringUTF8
	<gtPharoPatch: #Pharo>

	"Assume that the receiver represents a C string containing UTF8 characters and convert
	 it to a Smalltalk string."
	| stream index char |

	self isNull ifTrue: [ ^ nil ].

	type isPointerType ifFalse: [self error: ''External object is not a pointer type.''].
	stream := WriteStream on: ByteArray new.
	index := 1.
	[(char := handle unsignedByteAt: index) = 0 ] whileFalse: [
		stream nextPut: char.
		index := index + 1].
	^ [ ZnCharacterEncoder utf8 decodeBytes: stream contents ] on: ZnInvalidUTF8 do: [ stream contents asString ]'
classified: 'gt-pharo-patch'.

FFIUnixLibraryFinder compile:
'basePaths
	<gtPharoPatch: #Pharo>

	^ {
	(Smalltalk vm directory asFileReference parent / ''lib'') pathString.
	Smalltalk imageDirectory fullName.
	Smalltalk vm directory }'
classified: 'gt-pharo-patch'.

LGitLibrary compile:
'macLibraryName
	<gtPharoPatch: #Pharo>

 	^ FFIMacLibraryFinder findAnyLibrary: #(''libgit2.dylib'' ''libgit2.1.0.1.dylib'' ''libgit2.1.0.0.dylib'' ''libgit2.0.25.1.dylib'')'
classified: 'gt-pharo-patch'.

LGitLibrary compile:
'unix64LibraryName
	<gtPharoPatch: #Pharo>

	^ FFIUnix64LibraryFinder findAnyLibrary: #(
	    ''libgit2.so''
		"This name is wrong, but some versions of the VM has this library shipped with the bad name"
		''libgit2.1.0.0.so''
		''libgit2.so.1.0.0''
		''libgit2.so.1.0''
		''libgit2.so.1.1''
		''libgit2.so.0.25.1'')'
classified: 'gt-pharo-patch'.

LGitLibrary compile:
'win32LibraryName
	<gtPharoPatch: #Pharo>

    ^ FFIWindowsLibraryFinder findAnyLibrary: #(''git2.dll'' ''libgit2-1-0-0.dll'' ''libgit2.dll'')'
classified: 'gt-pharo-patch'.

LGitExternalObject compile:
'withReturnHandlerDo: callBlock
	<gtPharoPatch: #Pharo>
	| retry |

	retry := 3.
	^ [ callBlock value handleLGitReturnCode ]
				on: Error
				do: [ :ex |
					(ex messageText indexOfSubCollection: ''Connection timed out'') = 0 ifTrue:
						[ ex pass ].
					retry := retry - 1.
					retry > 0 ifTrue:
						[ Stdio stdout 
							<< ''retry: ''; 
							<< retry asString; 
							<< '': '';
							<< ex printString;
							lf.
						ex retry ]
					ifFalse:
						[ ex pass ] ]'
classified: 'exit code handling'.

CairoLibrary compile:
'macLibraryName
	<gtPharoPatch: #Pharo>

 	^ FFIMacLibraryFinder findAnyLibrary: #(''libcairo.dylib'' ''libcairo.2.dylib'')'
classified: 'gt-pharo-patch'.

CairoLibrary compile:
'win32LibraryName
	<gtPharoPatch: #Pharo>

 	^ FFIWindowsLibraryFinder findAnyLibrary: #(''cairo.dll'' ''libcairo-2.dll'')'
classified: 'gt-pharo-patch'.

ShMetaclassChanged compile:
'propagateToSubclasses: anotherBuilder
	<gtPharoPatch: #Pharo>

	anotherBuilder changes
		add: (self class new
				builder: anotherBuilder;
				yourself)'
classified: 'gt-pharo-patch'.

ShMetaclassChangeDetector compile:
'newChanges
	<gtPharoPatch: #Pharo>

	^ {ShMetaclassChanged new
			builder: builder;
			yourself.
		ShInstanceShapeChanged new
			builder: builder;
			yourself}'
classified: 'gt-pharo-patch'.

WriteStream compile: 'pastEndPut: anObject
	<gtPharoPatch: #Pharo>

	"Grow the collection, then put <anObject> at the current write position."

	collection := collection grownBy: (collection size max: 20).
	writeLimit := collection size.
	collection at: (position := position + 1) put: anObject.
	^ anObject'
classified: 'gt-pharo-patch'.

"Changes for string symbol comparison"
IcePackage compile: 'package: anObject
	package := anObject ifNotNil: [ anObject asSymbol ]' 
		classified: 'accessing'.

"Code to allow switch Iceberg repository implementations"
"----------------------"

(Object << #IceRepository
	slots: { #name . #workingCopy . #index . #commitsInPackageCache };
	sharedVariables: { #Registry . #RepositoryClass };
	tag: 'Core';
	package: 'Iceberg') install .

IceRepository class compile: 'repositoryClass: aClass
	<gtPharoPatch: #Pharo>

	RepositoryClass := aClass' classified: 'gt-pharo-patch'.

IceRepository class compile: 'repositoryClass
	<gtPharoPatch: #Pharo>

	^ RepositoryClass ifNil: [ RepositoryClass := IceLibgitRepository ]' classified: 'gt-pharo-patch'.

Iceberg class compile: 'bootstrapWithCommitId: commitId packageList: packageNameList
	<gtPharoPatch: #Pharo>

	| commit repository |
	repository := IceRepository repositoryClass new.
	commit := IceUnknownCommit new
		id: commitId;
		repository: repository;
 		yourself.
		
	repository name: ''iceberg''.
	repository workingCopy referenceCommit: commit.
	commit repository: repository.
	
	packageNameList do: [ :each |
		repository workingCopy basicAddPackage: (IcePackage
			named: each
			repository: repository) ].
	
	repository register' classified: 'gt-pharo-patch'.

IcePharoPlugin class compile: 'addProjectNamed: aName commit: aCommitId baselines: aCollection
	<gtPharoPatch: #Pharo>

	| repository commit workingCopy |

	repository := IceRepository repositoryClass new
		name: aName;
		yourself.
	
	commit := IceUnknownCommit new 
		repository: repository;
		id: aCommitId;
	 	yourself.

	workingCopy := IceWorkingCopy basicNew
		repository: repository;
		initialize;
		referenceCommit: commit;
		project: ((IceBasicProject onRepository: repository)
			sourceDirectory: ''src'';
			yourself);
		yourself.

	repository workingCopy: workingCopy.
	
	(aCollection 
		flatCollect: [ :each | (Smalltalk globals at: each) allPackageNames copyWith: each ] 
		as: Set)
		do: [ :each | 
			repository workingCopy basicAddPackage: (IcePackage
				named: each
				repository: repository) ].

	repository register' classified: 'gt-pharo-patch'.

IceMetacelloDuplicatedNotification compile: 'existingProjectRegistration
	<gtPharoPatch: #Pharo>

	| repository |
	repository := IceRepository repositoryClass new
		location: builder locationToUse.
	^ IceMetacelloProjectRegistration new
		version: repository head description;
		yourself' classified: 'gt-pharo-patch'.

CompiledMethod compile: '= aCompiledMethod
	<gtPharoPatch: #Pharo>
	
	^ (super = aCompiledMethod) 
		ifTrue: [
			self selector = aCompiledMethod selector ]
		ifFalse: [ false ]' classified: 'gt-pharo-patch'.

ReflectiveMethod compile: 'installMethod: aMethod
	<gtPharoPatch: #Pharo>
	"add to method dictionary"

	| oldMethod |
	oldMethod := ast methodClass methodDict at: aMethod selector ifAbsent: [  ].
	ast methodClass methodDict at: aMethod selector put: aMethod.
	SystemAnnouncer uniqueInstance
		announce: (#GtReflectiveMethodInstalled asClass new
				oldMethod: oldMethod;
				newMethod: aMethod;
				yourself)'.

RBAbstractClass compile: 'checkSelector: aSelector using: aMatcher
	<gtPharoPatch: #Pharo>
	| parseTree |
	parseTree := self parseTreeForSelector: aSelector.
	parseTree ifNotNil: [ aMatcher executeTree: parseTree initialAnswer: nil ].
	^ aMatcher answer'.

SystemVersion current major <= 12 ifTrue: [ 

#RBCreateAccessorsForVariableTransformation  asClass compile: 'findGetterMethod
	<gtPharoPatch: #Pharo>

	"Look for possible already existing getter method (a method accessing the instance variable in a class or its subclasses).
	This information will be used to avoid creating a new getter."

	^ self definingClass getterMethodFor: variableName'.

#RBCreateAccessorsForVariableTransformation asClass compile: 'findSetterMethod
	<gtPharoPatch: #Pharo>
	
	"Look for possible already existing setter method (a method accessing the instance variable in a class or its subclasses).
	This information will be used to avoid creating a new setter."

	^ self definingClass setterMethodFor: variableName'. ].

SystemVersion current major >= 13 ifTrue: [ 

#ReCreateAccessorsForVariableTransformation  asClass compile: 'findGetterMethod
	<gtPharoPatch: #Pharo>

	"Look for possible already existing getter method (a method accessing the instance variable in a class or its subclasses).
	This information will be used to avoid creating a new getter."

	^ self definingClass getterMethodFor: variableName'.

#ReCreateAccessorsForVariableTransformation asClass compile: 'findSetterMethod
	<gtPharoPatch: #Pharo>
	
	"Look for possible already existing setter method (a method accessing the instance variable in a class or its subclasses).
	This information will be used to avoid creating a new setter."

	^ self definingClass setterMethodFor: variableName'. ].

"--------------------"

"Make ProcessMonitorTestService thread-safe: forkedProcesses and testFailures are shared by all
tests (examples) of a TestExecutionEnvironment and changed from several processes.
One mutex guards every access; terminate, suspend and resume run outside of it."

(ProcessMonitorTestService hasInstVarNamed: 'mutex')
	ifFalse: [ ProcessMonitorTestService addInstVarNamed: 'mutex' ].

ProcessMonitorTestService compile: 'initialize
	<gtPharoPatch: #Pharo13>
	super initialize.

	mutex := Mutex new.
	self enableBackgroudFailuresSuspension.
	self useDefaultFailingStrategyForRunningProcesses.
	self useDefaultTerminationStrategyForRunningProcesses.
	forkedProcesses := WeakSet new.
	testFailures := OrderedIdentityDictionary new'
classified: 'initialization'.

ProcessMonitorTestService allInstancesDo: [ :each |
	(each instVarNamed: 'mutex') ifNil: [ each instVarNamed: 'mutex' put: Mutex new ] ].

ProcessMonitorTestService compile: 'handleNewProcess: aProcess
	<gtPharoPatch: #Pharo13>
	super handleNewProcess: aProcess.

	mutex critical: [ forkedProcesses add: aProcess ].

	aProcess on: UnhandledException do: [ :err |
		self handleBackgroundException: err]'
classified: 'controlling'.

ProcessMonitorTestService compile: 'recordTestFailure: anException
	<gtPharoPatch: #Pharo13>

	| activeProcess |
	activeProcess := Processor activeProcess.
	activeProcess isTerminating ifTrue: [
		"Do nothing for exceptions during process termination"
		^self ].

	mutex critical: [ testFailures at: activeProcess put: anException ]'
classified: 'controlling'.

ProcessMonitorTestService compile: 'runningProcesses
	<gtPharoPatch: #Pharo13>
	"Suspended processes are not scheduled and therefore they are not considered as running"
	^ (mutex critical: [ forkedProcesses copy ])
		reject: [ :each | each isTerminated or: [ each isSuspended ]]'
classified: 'accessing'.

ProcessMonitorTestService compile: 'terminateRunningProcesses
	<gtPharoPatch: #Pharo13>
	"Terminate outside of the mutex: a process can fork new processes while it is unwinding"
	(mutex critical: [ forkedProcesses copy ]) do: [:each | each terminate]'
classified: 'controlling'.

ProcessMonitorTestService compile: 'cleanUpAfterTest
	<gtPharoPatch: #Pharo13>
	super cleanUpAfterTest.

	shouldTerminateProcesses ifTrue: [
		self terminateRunningProcesses].
	mutex critical: [
		forkedProcesses removeAll.
		testFailures removeAll ].
	self enableBackgroudFailuresSuspension.
	self useDefaultFailingStrategyForRunningProcesses.
	self useDefaultTerminationStrategyForRunningProcesses'
classified: 'controlling'.

ProcessMonitorTestService compile: 'passBackgroundFailures
	<gtPharoPatch: #Pharo13>
	self disableBackgroudFailuresSuspension.
	self disableProcessesTermination.

	(mutex critical: [ testFailures keys ])
		select: [:each | each isSuspended ]
		thenDo: [:each | each resume ]'
classified: 'controlling'.

ProcessMonitorTestService compile: 'suspendedBackgroundFailures
	<gtPharoPatch: #Pharo13>
	^ (mutex critical: [ testFailures copy ]) associationsSelect: [ :each | each key isSuspended ]'
classified: 'accessing'.

ProcessMonitorTestService compile: 'testBackgroundFailures
	<gtPharoPatch: #Pharo13>
	^ (mutex critical: [ testFailures copy ])
		removeKey: executionEnvironment mainTestProcess ifAbsent: [ ];
		yourself'
classified: 'accessing'.

ProcessMonitorTestService compile: 'isTestProcessFailed: aProcess
	<gtPharoPatch: #Pharo13>

	^ mutex critical: [ testFailures at: aProcess ifPresent: [ true ] ifAbsent: [ false ] ]'
classified: 'testing'.

ProcessMonitorTestService compile: 'lock: aBlock
	<gtPharoPatch: #Pharo13>
	"Evaluate aBlock with me as its argument while holding my mutex, and answer its value.
	Use it to read or change #forkedProcesses or #testFailures safely from outside.
	The mutex is re-entrant for the same process, so my methods can be called inside aBlock.
	aBlock must not terminate, suspend or wait for other processes: they may need the lock"

	^ mutex critical: [ aBlock value: self ]'
classified: 'synchronization'.

"--------------------"

EpMonitor current enable.
Iceberg enableMetacelloIntegration: true.
