Create Procedure stage.sp_get_EmailList_Burst_KellyServicesCertDetail_230 (@intJobID int)

As
Begin

	/*************************************************************************
	Purpose : Returns list of files and Email to addresses for Kelly Services Push Burst report
	Inputs :
	Returns : None
	Created : 1/9/2020
	History :

	*************************************************************************/

	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @vcRegValue varchar(255)
	Declare @intClientID as int
	Declare @intJobRunLogID as int
	Declare @SAFEMODE as bit = 1
	Declare @ProdEnviorment as bit = 0
	Declare @SAFEMODE_SendTo as varchar(8000)
	Declare @BusinessDL as varchar(8000)
	Declare @BCC_BusinessDL_SendTo as varchar(8000)
	Declare @DatabaseName varchar(255)
	declare @JobDataConfigDetailID	int

	Set @varSPName = OBJECT_NAME(@@PROCID)

	Select
		@intClientID = mapEmployersID
	From mapJobs
	Where mapjobsID = @intJobID

	Select
		@intJobRunLogID = Cast(Value as int)
	From mapJobsRegistry
	Where	MapJobsID = @intJobID
		and KeyValue = 'CurrentJobRunLogID'

	Select
		@SAFEMODE_SendTo = value
	From mapJobsRegistry
	Where	Keyvalue = 'varEmail_Burst_SendTo_SAFEMODE'
		and mapJobsID = @intJobID

	Select
		@BusinessDL = value
	From mapJobsRegistry
	Where	Keyvalue = 'varEmail_Burst_SendTo_BusinessDL'
		and mapJobsID = @intJobID

	Select @JobDataConfigDetailID = Cast(Value as int)
	From mapJobsRegistry
	Where	MapJobsID = @intJobID
		and KeyValue = 'JobDataConfigDetailID'

	Select
		@DatabaseName = DatabaseName
	From mapServerAddresses
	Where mapServerAddressesID = 1

	If @DatabaseName = 'MapperP'
		Set @ProdEnviorment = 1
	Else
		Set @ProdEnviorment = 0

	If @ProdEnviorment = 1 and IsNull(@SAFEMODE_SendTo,'') = ''
		Set @SAFEMODE = 0
	Else
		Set @SAFEMODE = 1

	Select @varSPName = OBJECT_NAME(@@PROCID)

	/******************************************************************
	Check Enviorment and SafeMode Settings
	Note: Jobs Registry Key (varEmail_Burst_SendTo_SAFEMODE) is used as the SendTo,
	When running in Sub Production Enviorments, So that testing can be done.
	*******************************************************************/
	If @SAFEMODE = 1 and dbo.mapIsValidEmails(@SAFEMODE_SendTo) = 0
	Begin

		Select @varMessage = 'Error SendTo_SAFEMODE invalid email format:
	' + Cast(IsNull(@SAFEMODE_SendTo,'') as varchar)

		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

		RaisError(@varMessage, 16, 1)
	End

	Set @varMessage = 'Safe Mode Settings:(ProdEnv,SafeMode,@SAFEMODE_SendTo)
	' + Cast(@ProdEnviorment as varchar) + ',' + Cast(@SAFEMODE as varchar) + ',' + IsNull(@SAFEMODE_SendTo,'')

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varMessage

	Declare @BranchNumbers Table (
		Branch varchar(10),
		EmailAddress varchar(1000))

	Declare @BranchNumbersSummary Table (
		Branch varchar(max),
		EmailAddress varchar(1000))

	Insert Into @BranchNumbers
	Select Distinct
		RTrim (C.Field3),
		RTrim (C.Field2)
	From DataIOGenericFMLA_230 D
	Inner Join mapJobDataConfig C
		On	C.mapJobID = @intJobID
		And C.mapJobDataConfigDetailID = @JobDataConfigDetailID
		And C.Field3 = D.Field9
		And C.Field2 <> 'leavecontract@kellyservices.com'
	Where
		D.mapJobID = @intJobID
	And	D.mapErrorCode IS NULL


	Insert Into @BranchNumbersSummary
	Select
		Stuff((Select ',''' + Rtrim(B2.Branch) + '''' From @BranchNumbers B2 Where B2.EmailAddress = B.EmailAddress For XML Path('')),1,1,'') as ValueList,
		EmailAddress
	From @BranchNumbers B
	Group by B.EmailAddress

	If (@SAFEMODE = 1 and [DBO].[mapIsValidEmails](@SAFEMODE_SendTo) = 1) or (@SAFEMODE = 0 and @ProdEnviorment = 1)
	Begin

		Declare @ResSet Table (
			FilePath Varchar(1000),
			FileName Varchar(2000),
			EmailTo VarChar (1000),
			FileCompression Int,
			EmailTypeID Int,
			EmailBcc VarChar (1000),
			EmailSubject VarChar (1000),
			EmailBody varchar(1000))

		Insert Into @ResSet
		Select Distinct
			MFC.FileDirectory,
			IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,'') + '_' + EmailAddress + IsNull(MFC.FileNameSuffix,'') as FileName,
			EmailAddress,
			IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
			13,
			@BusinessDL,
			IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,''),
			'Attached, please find your daily (Monday through Friday) status report.'
		From mapFileCreator MFC
		Inner Join mapFieldFormats MFF
			On	MFC.mapFileFormatsID = MFF.mapFileFormatsID
		Inner Join mapTables MT
			On	MFF.mapTablesID = MT.mapTablesID
		Left Join mapJobFileCompressionFileCreator FCFC
			On	FCFC.mapFileCreatorID = mfc.mapFileCreatorID
		Inner Join @BranchNumbersSummary B
			On 1=1
		Where	MFC.mapJobsID = @intJobID
			And MFC.mapFileCreatorStandardID IS NULL
			And MFC.mapFileFormatsID IS Not NULL
			And IsNull(MFC.[ActiveFileCreatorStep],0) = 1
			And MFC.BurstSP Is Not Null

		Union

		Select Distinct
			MFC.FileDirectory,
			IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,'') + IsNull(MFC.FileNameSuffix,'') as FileName,
			rtrim(jr.Value),
			IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
			13,
			@BusinessDL,
			IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,''),
			'Attached, please find your daily (Monday through Friday) status report.'
		From mapFileCreator MFC
		Inner Join mapFieldFormats MFF
			On	MFC.mapFileFormatsID = MFF.mapFileFormatsID
		Inner Join mapTables MT
			On	MFF.mapTablesID = MT.mapTablesID
		Left Join mapJobFileCompressionFileCreator FCFC
			On	FCFC.mapFileCreatorID = mfc.mapFileCreatorID
		Inner join mapJobsRegistry jr
			On	MFC.mapJobsID = jr.mapJobsID
			And	jr.KeyValue = 'AllBranchesEmailDistributionList'
		Where	MFC.mapJobsID = @intJobID
			And MFC.mapFileCreatorStandardID IS NULL
			And MFC.mapFileFormatsID IS Not NULL
			And IsNull(MFC.[ActiveFileCreatorStep],0) = 1
			And MFC.BurstSP is Not null

		Update @ResSet
			Set EmailSubject = replace(EmailSubject,'encryptme','') + ' -- ' + EmailTo
		Where @SAFEMODE = 1
			And IsNull (@SAFEMODE_SendTo,'') Like '%_@__%.__%'
			And IsNull (@SAFEMODE_SendTo,'') Not Like '%@@%'

		Update @ResSet
			Set EmailTo = @SAFEMODE_SendTo
		Where @SAFEMODE = 1
			And IsNull(@SAFEMODE_SendTo,'') Like '%_@__%.__%'
			And IsNull(@SAFEMODE_SendTo,'') Not Like '%@@%'

		/******************************************************************
		Email Burst logging
		*******************************************************************/

		Declare @MaxFileNameLength int = 255

		Declare @Output Table (
			FileName Varchar(2000),
			FileNameSplit1 varchar(255),
			FileNameSplit2 varchar(255),
			FileNameSplit3 varchar(255),
			FileNameSplit4 varchar(255),
			FileNameSplit5 varchar(255),
			FileNameSplit6 varchar(255),
			FileNameSplit7 varchar(255),
			FileNameSplit8 varchar(255),
			FileNameSplit9 varchar(255),
			FileNameSplit10 varchar(255),
			FileNameSplit11 varchar(255),
			FileNameSplit12 varchar(255),
			FileNameSplit13 varchar(255),
			FileNameSplit14 varchar(255),
			FullFileName varchar(3000),
			EmailTo VarChar (1000),
			FileCompression Int,
			EmailTypeID Int,
			EmailBcc VarChar (1000),
			EmailSubject VarChar (1000),
			EmailBody varchar(1000),
			FileNameLength int)

		Insert Into @Output (
			FileName,
			FullFileName,
			EmailTo,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody)
		Select Distinct
			Stuff ((Select (',' + FileName) From @ResSet R2 Where R.EmailTo = R2.EmailTo and R.EmailSubject = R2.EmailSubject For XML Path('')) ,1,1,'') As FileName,
			Stuff ((Select (',' + FilePath + FileName) From @ResSet R2 Where R.EmailTo = R2.EmailTo and R.EmailSubject = R2.EmailSubject For XML Path('')) ,1,1,'') As FullFileName,
			EmailTo,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody
		From @ResSet R
		Where R.FileName Is Not Null

		Update @Output
		Set FileNameLength = Len(FileName)

		Update @Output
			Set FileNameSplit1 = Left(FileName,@MaxFileNameLength)
		Where FileNameLength > 0

		Update @Output
			Set FileNameSplit2 = SubString(fileName,@MaxFileNameLength+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength

		Update @Output
			Set FileNameSplit3 = SubString(fileName,@MaxFileNameLength*2+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*2

		Update @Output
			Set FileNameSplit4 = SubString(fileName,@MaxFileNameLength*3+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*3

		Update @Output
			Set FileNameSplit5 = SubString(fileName,@MaxFileNameLength*4+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*4

		Update @Output
			Set FileNameSplit6 = SubString(fileName,@MaxFileNameLength*5+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*5

		Update @Output
			Set FileNameSplit7 = SubString(fileName,@MaxFileNameLength*6+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*6

		Update @Output
			Set FileNameSplit8 = SubString(fileName,@MaxFileNameLength*7+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*7

		Update @Output
			Set FileNameSplit9 = SubString(fileName,@MaxFileNameLength*8+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*8

		Update @Output
			Set FileNameSplit10 = SubString(fileName,@MaxFileNameLength*9+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*9

		Update @Output
			Set FileNameSplit11 = SubString(fileName,@MaxFileNameLength*10+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*10

		Update @Output
			Set FileNameSplit12 = SubString(fileName,@MaxFileNameLength*11+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*11

		Update @Output
			Set FileNameSplit13 = SubString(fileName,@MaxFileNameLength*12+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*12

		Update @Output
			Set FileNameSplit14 = SubString(fileName,@MaxFileNameLength*13+1,@MaxFileNameLength)
		Where FileNameLength > @MaxFileNameLength*13

/*
		Insert Into ArchiveDataIOGenericFMLAHistory (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			mapArchiveBeginLogID,
			mapArchiveEndLogID,
			mapArchiveIsCurrent,
			mapArchiveIsDeleted,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field17,
			Field18,
			Field19,
			Field20)
		Select Distinct
			@intJobID, -- mapJobID
			@intJobRunLogID, -- mapJobRunLogID
			0, -- mapDirectionFlag
			0, -- mapSystemID
			@intClientID, -- mapClientID
			'E', -- mapRecordType
			NULL, -- mapActionCode
			null, -- mapErrorCode
			@intJobRunLogID, -- mapArchiveBeginLogID
			@intJobRunLogID, -- mapArchiveEndLogID
			1, -- mapArchiveIsCurrent
			0, -- mapArchiveIsDeleted
			left(FileName,255), -- KeyField1
			EmailTo + '~' + EmailSubject, -- KeyField2
			convert(varchar(50),getdate()), -- KeyField3
			EmailTo,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody,
			FileNameSplit1,
			FileNameSplit2,
			FileNameSplit3,
			FileNameSplit4,
			FileNameSplit5,
			FileNameSplit6,
			FileNameSplit7,
			FileNameSplit8,
			FileNameSplit9,
			FileNameSplit10,
			FileNameSplit11,
			FileNameSplit12,
			FileNameSplit13,
			FileNameSplit14
		From @Output R
*/
		Select
			EmailTo,
			FullFileName as FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody
		From @Output

	End
	Else
	Begin
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Using Email Burst - Safe Mode Settings: (ProdEnv, SafeMode, @SAFEMODE_SendTo )' + Cast(@ProdEnviorment as varchar) + ', ' + Cast(@SAFEMODE as varchar) + ', ' + IsNull(@SAFEMODE_SendTo,'')

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

		RaisError(@varMessage, 16, 1)
	End
End
Go

Exec dba.StageToDBO
Go
