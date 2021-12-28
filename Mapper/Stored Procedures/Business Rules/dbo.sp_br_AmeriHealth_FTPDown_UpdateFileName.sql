create procedure [stage].[sp_br_AmeriHealth_FTPDown_UpdateFileName]
(
	@intEmployersID as int, 
	@intJobsID 		as int,
	@mapJobsFTPID	as int 
)
AS
Begin
Begin Try 
/******************************************************************
Purpose :	This Proc will update the job FileName in mapFileLoadLocations & mapJobsFTP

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

Declare @DefaultFileNamePrefix as varchar(200) = 
		isnull((Select Value from mapJobsRegistry where mapJobsID = @intJobsID and KeyValue  = 'BR_DefaultFileNamePrefixFTPDown'),'')

Declare @DayofTheWeek as varchar(20) = (Select DateName(dw,Getdate()))

Declare @PrevoiusWorkDate as Date =
(
Select 
	Case 
	when @DayofTheWeek = 'Sunday'  then dateadd(day,-2,getDate())
	when @DayofTheWeek = 'Monday'  then dateadd(day,-3,getDate())
	Else dateadd(day,-1,getDate()) end 
)

Declare @PreWorkDate as Varchar(10) = REPLACE(CONVERT (CHAR(10), @PrevoiusWorkDate, 101),'/','')

/*************************************************************************
Update File Name in mapFileCreator
*************************************************************************/

Set @varLogMsg = 'Update FileName in mapJobsFTP: ' + @DefaultFileNamePrefix + @PreWorkDate + '.xlsx'

	Update mapJobsFTP 
	Set GetFilename = @DefaultFileNamePrefix + @PreWorkDate + '.xlsx'
	Where mapJobsID = @intJobsID and mapJobsFTPID = @mapJobsFTPID

EXEC sp_dp_LogDataProcessorState @intJobsID, -1, 0, @varSPName, @varLogMsg 


Set @varLogMsg = 'Update FileName in mapFileLoadLocations: ' + @DefaultFileNamePrefix + @PreWorkDate + '.xlsx'

	Update mapFileLoadLocations 
	Set Filename = @DefaultFileNamePrefix + @PreWorkDate + '.xlsx'
	Where mapJobsID = @intJobsID and mapJobsFTPID = @mapJobsFTPID
		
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
Go
DBA.stagetodbo
Go
