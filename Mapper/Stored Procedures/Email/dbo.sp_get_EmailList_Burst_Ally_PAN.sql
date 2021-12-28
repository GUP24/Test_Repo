Create Procedure stage.sp_get_EmailList_Burst_Ally_PAN
	(
		@intJobID int
	)

As
Begin

/*************************************************************************
Purpose : Returns list of files and Email to addresses for Ally PAN Email Report
Inputs :
Returns : None
Created : 09-Dec-2019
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
		MTo.EmailAddress,
		MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
		IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
		13 As EmailTypeID,
		Null,
		Null,
		Null
	From mapFileCreator MFC
	Inner Join mapJobsEmailTo MTo
		On	MTo.mapJobsId = MFC.mapJobsID
		And	MTo.eeEmailTypesId = 13
		And	MTo.Active = 1
	Left Join mapJobFileCompressionFileCreator FCFC  
		On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
	Where	MFC.mapJobsID = @intJobID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.FileNameSuffix = '.xls'

	Select
		EmailTo,
		FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody
	From @ResSet Res
	Order By EmailTo

End
Go

Exec DBA.StageToDBO
Go
