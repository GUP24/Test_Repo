Create Procedure stage.sp_JobLogic_Polaris_Railroad_FileConvert (
				@intEmployersID  as int,   
				@intJobsID    as int) 

As


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Polaris Railroad File Convert

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Sean Macklin		27-Apr-2012		Created per QC# 157469

History:	

Notes:		

Sample:

Declare	@intEmployersID		int
Declare	@intJobsID			int

Set 	@intEmployersID		= 962
Set		@intJobsID 			= 2151



EXEC 	[dbo].[sp_JobLogic_Polaris_Railroad_FileConvert]	@intEmployersID, 
															@intJobsID
*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)
Declare @varStoredProc			varchar(200)
Declare @varLogMsg				varchar(200)
Declare @intLogLoadID			int  
Declare @vcRegValue				varchar(255)  

/*
	Declare	@intEmployersID		int
	Declare	@intJobsID			int

	Set 	@intEmployersID		= 962
	Set		@intJobsID 			= 2151
*/

Set NoCount On

Set @varStoredProc = 'sp_JobLogic_Polaris_Railroad_FileConvert'

/*************************************************************************  
 Get Last Load Loag Id
*************************************************************************/  
  
Exec sp_mapGetDBRegValue @intEmployersID,   
		        @intJobsID,   
				'RestoreArchiveFromLoadLogID',  
				@vcRegValue OUTPUT  
         
Set @intLogLoadID = IsNull(@vcRegValue,-1)  

/**********************************************************************************************	
Update Record Type I7 Date Format
**********************************************************************************************/

Update carPolarisI7RecordIn
	Set Filler1		= Null,
		PayBegin	= Left (car.PayBegin,2) + '-' + SubString (car.PayBegin,3,2) + '-20' + Right (car.PayBegin,2),
		PayEnd		= Left (car.PayEnd,2) + '-' + SubString (car.PayEnd,3,2) + '-20' + Right (car.PayEnd,2),
		PaidDate	= Left (car.PaidDate,2) + '-' + SubString (car.PaidDate,3,2) + '-20' + Right (car.PaidDate,2),
		CompDays	= Cast (Cast (CompDays As Int) As VarChar),
		AmountPaid	= Cast (Cast (AmountPaid As Int) As VarChar)
From carPolarisI7RecordIn car
Where mapJobsID = @intJobsID

/**********************************************************************************************	
Update Record Type I8 Date Format
**********************************************************************************************/

Update carPolarisI8RecordIn
	Set Filler1		= Null,
		BeginDate	= Left (car.BeginDate,2) + '-' + SubString (car.BeginDate,3,2) + '-20' + Right (car.BeginDate,2),
		EndDate		= Left (car.EndDate,2) + '-' + SubString (car.EndDate,3,2) + '-20' + Right (car.EndDate,2)
From carPolarisI8RecordIn car
Where mapJobsID = @intJobsID

/**********************************************************************************************	
Setup mapFileCreator for created files
**********************************************************************************************/
Delete mapFileCreator
Where mapJobsId = @intJobsID
	And ActiveFileCreatorStep = 0
		
Insert Into mapFileCreator (	
	mapFileCreatorId,
	mapEmployersID,
	mapJobsID,
	mapFileFormatsID,
	ProcessOrder,
	FileDirectory,
	FileNamePrefix,
	FileName,
	FileNameSuffix,
	SQLStatement,
	UseSQL,
	ParentFileFormatsID,
	ChapterNames,
	mapFileTypesID,
	ArchiveFile,
	EncryptFile,
	mapJobsEncryptionTypeID,
	mapJobsFTPID,
	mapDelimTypesID,
	PrintHeader,
	mapFileCreatorStandardID,
	EOLDelimTypesID,
	ActiveFileCreatorStep,
	SortFile)
Select
	Cast (Cast (car.mapJobsId As VarChar) + Cast (car.RecordId As VarChar) As Int) * -1,
	FC.mapEmployersID,
	FC.mapJobsID,
	FC.mapFileFormatsID,
	FC.ProcessOrder,
	FC.FileDirectory,
	FC.FileNamePrefix,
	car.RecordId,
	FC.FileNameSuffix,
	FC.SQLStatement,
	FC.UseSQL,
	FC.ParentFileFormatsID,
	FC.ChapterNames,
	FC.mapFileTypesID,
	FC.ArchiveFile,
	FC.EncryptFile,
	FC.mapJobsEncryptionTypeID,
	2100,
	FC.mapDelimTypesID,
	FC.PrintHeader,
	FC.mapFileCreatorStandardID,
	FC.EOLDelimTypesID,
	0,
	FC.SortFile
From carPolarisI7RecordIn car
Inner Join mapFileCreator FC
	On	FC.mapJobsId = car.mapJobsId
	And	FC.mapFileFormatsId = 1841
	And FC.ActiveFileCreatorStep = 1
Where car.mapJobsID = @intJobsID
	
Insert Into mapFileCreator (	
	mapFileCreatorId,
	mapEmployersID,
	mapJobsID,
	mapFileFormatsID,
	ProcessOrder,
	FileDirectory,
	FileNamePrefix,
	FileName,
	FileNameSuffix,
	SQLStatement,
	UseSQL,
	ParentFileFormatsID,
	ChapterNames,
	mapFileTypesID,
	ArchiveFile,
	EncryptFile,
	mapJobsEncryptionTypeID,
	mapJobsFTPID,
	mapDelimTypesID,
	PrintHeader,
	mapFileCreatorStandardID,
	EOLDelimTypesID,
	ActiveFileCreatorStep,
	SortFile)
Select
	Cast (Cast (car.mapJobsId As VarChar) + Cast (car.RecordId As VarChar) As Int) * -1,
	FC.mapEmployersID,
	FC.mapJobsID,
	FC.mapFileFormatsID,
	FC.ProcessOrder,
	FC.FileDirectory,
	FC.FileNamePrefix,
	car.RecordId,
	FC.FileNameSuffix,
	FC.SQLStatement,
	FC.UseSQL,
	FC.ParentFileFormatsID,
	FC.ChapterNames,
	FC.mapFileTypesID,
	FC.ArchiveFile,
	FC.EncryptFile,
	FC.mapJobsEncryptionTypeID,
	2100,
	FC.mapDelimTypesID,
	FC.PrintHeader,
	FC.mapFileCreatorStandardID,
	FC.EOLDelimTypesID,
	0,
	FC.SortFile
From carPolarisI8RecordIn car
Inner Join mapFileCreator FC
	On	FC.mapJobsId = car.mapJobsId
	And	FC.mapFileFormatsId = 1842
	And FC.ActiveFileCreatorStep = 1
Where car.mapJobsID = @intJobsID


Return


ErrorHandler:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	Select @varMessage = 
		Case @intError
			When 10 THEN 'Error at ' + @varLogMsg
			Else 'General Error at #' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RaisError(@varMessage, 16, 1)

	Return

go
dba.stagetodbo
go
