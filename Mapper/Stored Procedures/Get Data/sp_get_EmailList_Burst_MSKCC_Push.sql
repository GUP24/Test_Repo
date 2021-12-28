Create Procedure stage.sp_get_EmailList_Burst_MSKCC_Push
	(
		@intJobID int
	)

As
Begin

/*************************************************************************
Purpose : Returns list of files and Email to addresses for MSKCC Email Burst report
Inputs :
Returns : None
Created : 29-Sep-2017
History :

*************************************************************************/
	Declare @ResSet Table (	EmailTo VarChar (1000),
							FileName Varchar(1000),
							FileCompression Int,
							EmailTypeID Int,
							EmailBcc VarChar (1000),
							EmailSubject VarChar (1000),
							EmailBody VarChar (max),
							Idx VarChar (100))






	Insert Into @ResSet (
		EmailTo,
		FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody)
	Select Distinct
		D.Field50,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier1_' + Rtrim (D.Field50) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'Supervisor Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		Null
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And D.Field50 Is Not Null

Union All

	Select Distinct
		D.Field51,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier2_' + Rtrim (D.Field51) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'Manager Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		Null
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And D.Field51 Is Not Null

Union All

	Select Distinct
		D.Field52,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier3_' + Rtrim (D.Field52) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		Null,
		Null
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
		And D.Field52 Is Not Null

Union All

	Select Distinct
		MTo.EmailAddress,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Nursing_' + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		'Nursing Weekly Leave Absences Status Report ' + Convert (VarChar, GetDate(),101),
		Null
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join DataIOGenericFMLA D
		On	mapJobID = MFC.mapJobsId
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Inner Join mapJobsEmailTo MTo
		On	MTo.mapJobsId = MFC.mapJobsID
		And	MTo.eeEmailTypesId = 13
		And	MTo.Active = 1
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP Is Not Null
--		And D.Field54 In ('Nurse Anesthetist Job Group','Nursing','Nursing Support Job Group')
		And D.Field54 In ('Nursing')

	Order By 1

	Select
		EmailTo,
		'D:\CustomerTemplates\MSKCC\Unum How to Read Email.pptx,' + FileName As FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody
	From @ResSet Res
	Order By Res.FileName

End

go
dba.stagetodbo
go
