CREATE PROCEDURE stage.sp_DataIO_Move_Navilink_FML_Remove_HistorialLeaves                                                              
       (                                                                
        @intClientID  int,                                                                
        @intJobID    int,                                                                
        @intSystemID  int,                                                                
        @intDirectionFlag int,
        @intJobRunLogID  int,
        @dteRunDate  datetime
       )                                                                
                                                                
                                                                
AS                                                                
                                                                
                                                                
/******************************************************************                                                                
Purpose : This Proc will remove all records from the NL tables in Mapper containing
          Claims with historial leaves.  
          
                                                                    
Inputs  :  mapClientID                                                                
   	   mapJobID                                                                
   	   mapSystemID                                                                
           mapDirectionFlag     
           mapJobRunLogID
           mapJobRunDate
                                                                  
Returns :  None                                                                
                                                                
Authors :  Richard W Collins		9/8/2014      
           QC #189937 - Initial Version
                                                                
History:                                           
                                                                
Notes:                

DECLARE @intClientID as int
DECLARE @intJobID as int
DECLARE @intSystemID as int
DECLARE @intDirectionFlag as int
DECLARE @intJobRunLogID as int
DECLARE @dteRunDate as datetime


SET @intClientID = 20027
SET @intJobID = 1660
SET @intSystemID = 9
SET @intDirectionFlag = 0
SET @intJobRunLogID = -1
SET @dteRunDate = getdate()

EXEC sp_DataIO_Move_Navilink_FML_Remove_HistorialLeaves @intClientID,
                                                        @intJobID,
                                                        @intSystemID,
                                                        @intDirectionFlag,
                                                        @intJobRunLogID,
                                                        @dteRunDate

                                                                
*******************************************************************/                                                                

/*

DECLARE @intClientID as int
DECLARE @intJobID as int
DECLARE @intSystemID as int
DECLARE @intDirectionFlag as int
DECLARE @intJobRunLogID as int
DECLARE @dteRunDate as datetime


SET @intClientID = 20027
SET @intJobID = 1660
SET @intSystemID = 9
SET @intDirectionFlag = 0
SET @intJobRunLogID = -1
SET @dteRunDate = getdate()

*/
                                                
                                                   
DECLARE @varMessage   varchar(2000)                                                                
DECLARE @varSPName   varchar(100)                                                                
DECLARE @varLogMsg   varchar(255)       

DECLARE @intCurRecord as int = 0
DECLARE @intTotalRecords as int = 0
DECLARE @intEmployerPartyID as int = 0


Set @varSPName = OBJECT_NAME(@@PROCID)          
                                                    
                                        
                                     
BEGIN TRY         

/*************************************************************************                        

  Save all EmployerPartyIDs with the Exclude Historial Leave
  setting into a temp table for looping

************************************************************************/ 
CREATE TABLE #tmpEmployerPartyIDs
(
	RecordID int identity(1,1),
	EmployerPartyID int
)

INSERT INTO #tmpEmployerPartyIDs (EmployerPartyID)
SELECT EmployerPartyID
FROM mapJobFMLDataLoaderConfig
WHERE mapJobID = @intJobID

SELECT @intTotalRecords = COUNT(*)
FROM #tmpEmployerPartyIDs

/*************************************************************************                        

  Loop through all EmployerPartyIDs with the Exclude Historial Leave
  setting

************************************************************************/      
WHILE(@intCurRecord < @intTotalRecords)
BEGIN

  SET @intCurRecord = @intCurRecord + 1

  SELECT @intEmployerPartyID = EmployerPartyID
  FROM #tmpEmployerPartyIDs t
  WHERE t.RecordID = @intCurRecord


  /*************************************************************************                        

	   Remove Leave Periods without a Claim ID in the NLLeaveEvent table
	   where we are omitting historical leaves 

  ************************************************************************/                                              
  SET  @varLogMsg = 'Load TMP Table with Historical Leaves Claim IDs EmployerPartyID (' + CAST(@intEmployerPartyID as varchar) + ') '

  CREATE TABLE #tmpHistorialLeaves
  (
	  ClaimID int,
	  EmploymentID int
  )

  INSERT INTO #tmpHistorialLeaves
  SELECT ClaimID, EmploymentID
  FROM NLLeaveEvent LV
  WHERE LV.mapJobID = @intJobID
  AND LV.mapJobRunDate = @dteRunDate
  --9767 is the Enterprise Codeset value for historial leaves
  AND LV.TakeOverTypeID = 9767
  AND LV.EmployerPartyID = @intEmployerPartyID

  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


  CREATE NONCLUSTERED INDEX t ON #tmpHistorialLeaves 
  (
    ClaimID ASC
  )

  CREATE NONCLUSTERED INDEX t2 ON #tmpHistorialLeaves 
  (
    EmploymentID ASC
  )

  SET  @varLogMsg = 'Delete Historical Leaves from NLLeaveEvent Table EmployerPartyID (' + CAST(@intEmployerPartyID as varchar) + ') '  

  DELETE LV
  FROM NLLeaveEvent LV
  INNER JOIN #tmpHistorialLeaves t
    ON t.ClaimID = LV.ClaimID
  WHERE LV.mapJobID = @intJobID
  AND LV.mapJobRunDate = @dteRunDate

  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


  SET  @varLogMsg = 'Delete Historical Leaves from NLLeavePeriod Table EmployerPartyID (' + CAST(@intEmployerPartyID as varchar) + ') '  

  DELETE LP
  FROM NLLeavePeriod LP
  INNER JOIN #tmpHistorialLeaves t
    ON t.ClaimID = LP.ClaimID
  WHERE LP.mapJobID = @intJobID
  AND LP.mapJobRunDate = @dteRunDate

  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


  SET  @varLogMsg = 'Delete Historical Leaves from NLClaim Table EmployerPartyID (' + CAST(@intEmployerPartyID as varchar) + ') '

  DELETE CL
  FROM NLClaim CL
  INNER JOIN #tmpHistorialLeaves t
    ON t.ClaimID = CL.ClaimID
  WHERE CL.mapJobID = @intJobID
  AND CL.mapJobRunDate = @dteRunDate

  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


  SET  @varLogMsg = 'Delete Historical Leaves from NLEmployment Table EmployerPartyID (' + CAST(@intEmployerPartyID as varchar) + ') '

  DELETE E
  FROM NLEmployment E
  INNER JOIN #tmpHistorialLeaves t
    ON t.EmploymentID = E.EmploymentID
  WHERE E.mapJobID = @intJobID
  AND E.mapJobRunDate = @dteRunDate

  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


  SET  @varLogMsg = 'Delete Historical Leaves from NLEmploymentPeriod Table EmployerPartyID (' + CAST(@intEmployerPartyID as varchar) + ') ' 

  DELETE EP
  FROM NLEmploymentPeriod EP
  INNER JOIN #tmpHistorialLeaves t
    ON t.EmploymentID = EP.EmploymentID
  WHERE EP.mapJobID = @intJobID
  AND EP.mapJobRunDate = @dteRunDate

  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                               


  DROP TABLE #tmpHistorialLeaves

END -- WHILE


DROP TABLE #tmpEmployerPartyIDs


END TRY                                                              
                                                              
BEGIN CATCH                                   
                                                                
                                                                  
      --Get the SP Name                                                                
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                                                
                                                                
   -- Store the Error Message in the var                                                                
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                             
                                                            
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                                
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                
                                    
   /*************************************************************************                                                                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                
   *************************************************************************/                                                                
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                
                                                                   
                                                                   
   RAISERROR(@varMessage, 16, 1)                                                                
                                                                
   END CATCH; 

go
dba.stagetodbo
go
