Create PROCEDURE stage.sp_CustomTrackChange_AmeriHealthPushV2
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
 Update Cancelled Rows that have been re-added 
*******************************************************************/
	Set @varLogMsg = 'Update Cancelled Rows that have been re-added.'

	Select MapJobID, KeyField1,	KeyField2,	KeyField3 
	into #TmpPreRemoved 
	from ArchiveDataIOGeneric_200
	Where MapJobID = @intJobID
	and mapActionCode = 'T'

	Update DATIO
	set DATIO.mapActionCode = 'A'

	from DataIOGeneric_200 DATIO
	join #TmpPreRemoved TR
		on TR.MapJobID = DATIO.MapJobID
		and TR.KeyField1 = DATIO.KeyField1
		and TR.KeyField2 = DATIO.KeyField2
		and TR.KeyField3 = DATIO.KeyField3
	Where DATIO.mapJobID = @intJobID
	and isnull(DATIO.mapActionCode,'') <> 'T'
	AND DATIO.mapErrorCode IS NULL  
	AND DATIO.mapRecordType = 'D'

	Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Get Action Needed
*******************************************************************/ 
Set @varLogMsg = 'Get Action Needed' 

	Select Distinct 
		Keyfield1 as ManagerEMPLID 
		Into #ALLManagerEMPLIDs
	FROM DataIOGeneric_200
	Where mapJobID = @intJobID
	AND mapDirectionFlag = 0 
	AND mapErrorCode IS NULL  
	AND mapRecordType='D'
	AND isnull(mapActionCode,'') <> 'T'

	Update D
	Set 
		D.Field10 =	
		(
		Case 
		When D.mapActionCode = 'A' then D.mapActionCode
		When D.mapActionCode = 'C' then D.mapActionCode
		When D.mapActionCode = 'T' and AllManagerIDs.ManagerEMPLID is not null then 'R' else 'T'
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
			On AllManagerIDs.ManagerEMPLID = D.Keyfield1

	Where D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0 
	AND D.mapErrorCode IS NULL  
	AND D.mapActionCode IS Not NULL
	AND D.mapRecordType='D' 

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Change Records:
If a user has more than one location, 
We only need one row and the location field can be blank
*******************************************************************/ 

--Set @varLogMsg = 'Set Multi-locations' 


--	Select D.KeyField1 as ManagerEMPLID, Count(KeyField2) as NumLocations 
--	into #MultiLocations
--	From DataIOGeneric_200 D
--	where 
--		D.mapJobID = @intJobID 
--		AND D.mapDirectionFlag = 0 
--		AND D.mapErrorCode IS NULL  
--		AND D.mapActionCode = 'C'
--	Group by D.KeyField1
--	Having Count(KeyField2)  > 1 

--	Update D 
--	Set Field9 = Max(Field9)
--	FROM DataIOGeneric_200 D  

--		Join #MultiLocations ML
--			On ML.ManagerEMPLID = D.Keyfield1

--	Where D.mapJobID = @intJobID
--	AND D.mapDirectionFlag = 0 
--	AND D.mapErrorCode IS NULL  
--	AND D.mapActionCode = 'C'

--Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
--EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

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
