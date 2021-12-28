Create PROCEDURE stage.sp_CustomTrackChange_Idexx_Registration
	(  
		@intClientID  		as int,   
		@intJobID    		as int, 
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

As                                                                                                
Begin
Begin Try 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for AmeriHealth 
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Séamus Cunningham 2019-08-16 
History : 
Notes : New Feed TASK0348118 
 
*******************************************************************/

	Declare @intError    int 
	Declare @varMessage    varchar(255) 
	Declare @varSPName    varchar(50) 
 
	Declare @varStoredProc   varchar(200) 
	Declare @varLogMsg    varchar(500) 

	Declare @vcRegValue    varchar(255) 
	Declare @dteRunDate    DateTime                       

	SELECT @varStoredProc = OBJECT_NAME(@@PROCID)
/****************************************************************** 
Get Action Needed
*******************************************************************/ 
Set @varLogMsg = 'Get Action Needed' 

	Select Distinct 
		Keyfield2 as ManagerEMPLID 
		Into #ALLManagerEMPLIDs
	FROM DataIOGeneric_200
	Where mapJobID = @intJobID
	AND mapDirectionFlag = 0 
	AND mapErrorCode IS NULL 
	AND isnull(mapActionCode,'') <> 'T'
	AND mapRecordType='D'


	Update D
	Set 
		D.Field10 =	
		(
		Case 
		When D.mapActionCode = 'A' then 'Add'
		When D.mapActionCode = 'C' then 'Change'
		When D.mapActionCode = 'T' and AllManagerIDs.ManagerEMPLID is not null then 'Remove' else 'Terminate'
		End 
		),  /* Action Needed */

		D.Field61 =	
		(
		Case 
		When D.mapActionCode = 'A' then '04'
		When D.mapActionCode = 'C' then '02'
		When D.mapActionCode = 'T' and AllManagerIDs.ManagerEMPLID is not null then '03' else '01'
		End 
		)	/* Record Order */																								

	FROM DataIOGeneric_200 D  

		Left join #ALLManagerEMPLIDs AllManagerIDs
			On AllManagerIDs.ManagerEMPLID = D.Keyfield2

	Where D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0 
	AND D.mapErrorCode IS NULL  
	AND D.mapActionCode IS Not NULL
	AND D.mapRecordType='D' 

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Report One Terminate Row per manager, (Max Report Group)
*******************************************************************/
Set @varLogMsg = 'Report One Terminate Row, per manager (Error code 91) ' 

Select 
	KeyField1, 
	KeyField2,
	Max(KeyField3) as KeyField3
	
	into #TmpTERMs

	from DataIOGeneric_200 

	Where mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND mapActionCode = 'T'
	and Field10 = 'Terminate'
	AND mapRecordType='D' 

Group by 
	KeyField1, 
	KeyField2


Update D 

	Set mapErrorCode = 91

from DataIOGeneric_200 D

	Left Join #TmpTERMs T
	On D.KeyField1 = T.KeyField1
	and D.KeyField2 = T.KeyField2
	and D.KeyField3 = T.KeyField3

	Where mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND mapErrorCode IS NULL
	AND mapActionCode = 'T'
	and Field10 = 'Terminate'
	AND mapRecordType='D' 
	and T.KeyField3 is null

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

Drop table #TmpTERMs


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
 
 /************************************************************************* 
  Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0 
 
 RaisError(@varMessage, 16, 1) 
 
End Catch 
End

go
dba.stagetodbo
go
