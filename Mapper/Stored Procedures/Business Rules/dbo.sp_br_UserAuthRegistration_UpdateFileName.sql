create procedure [stage].[sp_br_UserAuthRegistration_UpdateFileName]
(
	@intEmployersID as int, 
	@intJobsID 		as int
)
AS
Begin
Begin Try 
/******************************************************************
Purpose :	This Proc will update the job FileName based on the RestoreArchiveFromLoadLogID and BR_DefaultFileNamePrefix RegistryKeys.
			If these keys are not present no changes will be made to the filename on the mapFileCreator table. 

Inputs  :   @intEmployersID					=	Mapper EmployersID
			@intJobsID						=	Mapper Job ID
					
Returns :   None

Authors	:	Séamus Cunningham		08/27/2019

History:	

Notes:
*******************************************************************/

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)

Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 

DECLARE	@varStaticFileName			varchar(255)
DECLARE	@varStaticErrorFileName		varchar(255)
DECLARE @intDateFormat 				int

SELECT @varSPName = OBJECT_NAME(@@PROCID)

SET NOCOUNT ON

/*************************************************************************
Get Registry Keys
*************************************************************************/

Declare @RestoreArchiveID as int = 
		isnull((Select Value from mapJobsRegistry where mapJobsID = @intJobsID and KeyValue  = 'RestoreArchiveFromLoadLogID'),-1)

Declare @DefaultFileNamePrefix as varchar(200) = 
		isnull((Select Value from mapJobsRegistry where mapJobsID = @intJobsID and KeyValue  = 'BR_DefaultFileNamePrefix'),'')

/*************************************************************************
Update File Name in mapFileCreator
*************************************************************************/
Set @varLogMsg = 'Update File Name in mapFileCreator' 

	If @RestoreArchiveID = -1 and @DefaultFileNamePrefix <> ''
	Begin
		Update mapFileCreator
		Set 
			FileNamePrefix = @DefaultFileNamePrefix + 'Full_' ,

			FileName = CONVERT(varchar(10), GETDATE(), 112)
			+ REPLACE(CONVERT(varchar(5), GETDATE(), 108), ':', '')
	
		where mapJobsID = @intJobsID and ActiveFileCreatorStep = 1
	End
	Else If @RestoreArchiveID > 0 and @DefaultFileNamePrefix <> '' 
	Begin
		Update mapFileCreator
		Set  
			FileNamePrefix = @DefaultFileNamePrefix + 'Delta_' ,

			FileName = CONVERT(varchar(10), GETDATE(), 112)
			+ REPLACE(CONVERT(varchar(5), GETDATE(), 108), ':', '')
	
		where mapJobsID = @intJobsID and ActiveFileCreatorStep = 1
	End
	
EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varSPName, @varLogMsg 

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 

Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)
 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
 EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varStoredProc, @varLogMsg 

 RAISERROR(@varMessage, 16, 1)
 
End Catch 
End
GO
DBA.StageToDBO
GO

