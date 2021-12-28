 Create Procedure stage.sp_TCS_JobLogic_NetJets_T01 (  
 @intClientID as int,    
 @intJobID as int,    
 @intSystemID as int,    
 @intJobRunLogID as int,    
 @intTestMode as int,    
 @intAuditMode as int,    
 @intTrackChanges as int)    
    
As Begin    
    
 /******************************************************************    
 Purpose : This Proc will run job-specific logic for the TCS feed for Colas  
    
 Inputs : ClientID    
 JobID    
 TestMode    
 AuditMode    
 TrackChanges    
    
 Returns : None    
    
 Authors : Rachel Farris November 12, 2020  
 History :    
 RRF-11/12/2020 - TASK0474603  New Mapper Job for NetJets 
  Jay Buckley November 10, 2021 TASK0592312 remove code to error out FMLA records
    for Business Unit EJM2.
       
 Notes :    
    
 *******************************************************************/    
    
 Declare @intError int    
 Declare @varMessage varchar(255)    
 Declare @varSPName varchar(50)    
    
 Declare @varStoredProc varchar(200)    
 Declare @varLogMsg varchar(500)    
 Declare @vcRegValue varchar(255)    
        Declare @dteRunDate as datetime    
  declare @CustNumber varchar(200)    
   declare @CustName varchar(200)    
    
 /*    
 Declare @intClientID int    
 Declare @intJobID int    
 Declare @intJobRunLogID int    
 Declare @intTestMode int    
 Declare @intAuditMode int    
 Declare @intTrackChanges int    
  
    
 SET @intClientID = 22166  
 SET @intJobID = 7627  
 SET @intJobRunLogID = -1    
 SET @intTestMode = 1    
 SET @intAuditMode = 0    
 SET @intTrackChanges = 0    
  
 */    
     
 Set @varStoredProc = 'sp_TCS_JobLogic_NetJets_T01'    
    
 Begin Try    
   /******************************************************************                                                                        
          Set Run Date                                                                        
          *******************************************************************/                                                                         
          SET @varLogMsg = 'Set Run Date'                                                                
                                                                        
          EXEC sp_mapGetDBRegValue @intClientID,                                                               
                   @intJobID,                                                               
                   'JobRunDate',                               
                   @vcRegValue OUTPUT                                                              
                  
          IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                              
          BEGIN                                                              
                   SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                             
          END                                                    
          ELSE                                                              
          BEGIN                                                           
                   SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                                  
          END    
    
 /******************************************************************                                                                        
   Get Customer Number                                                                        
 *******************************************************************/                                                                         
 SET @varLogMsg = 'Get TCS Customer Number'                                                                
                                                              
 Set @CustNumber =     
  (Select SourceExternalID from mapEmployers where mapEmployersID = @intClientID)                        
   
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
 /******************************************************************                                                                    
   Get Customer Name                                                                        
 *******************************************************************/                                                                         
 SET @varLogMsg = 'Get TCS Customer Name'                                                                
                                                              
 Set @CustName =     
  (Select EmployerName from mapEmployers where mapEmployersID = @intClientID)                        
   
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR        
  
 /*****************************************************************************    
 Error out Heder and create a new one    
 ******************************************************************************/    
 Set @varLogMsg = 'Error out Header and Create new'    
     
 Update HDR  
  Set HDR.mapErrorCode = 99    
 From DataIOTCSHeader HDR    
  Inner Join mapEmployers me        
     on me.mapEmployersID = @intClientID     
     WHERE HDR.mapJobID = @intJobID       
     AND HDR.mapDirectionFlag = 0      
    
    
      
 INSERT INTO DataIOTCSHeader  
(  
  mapDataChangeDate  
 ,mapJobID  
 ,mapJobRunLogID  
 ,mapDirectionFlag  
 ,mapSystemID  
 ,mapClientID  
 ,RecordType  
 ,ProcessDateTime  
 ,CustomerNumber  
 ,CustomerName  
 ,EnrollmentType  
 ,FileVersion  
)  
Values(  
  getdate()  
 ,@intJobID  
 ,@intJobRunLogID  
 ,0  
 ,@intSystemID  
 ,@intClientID  
 ,'01'  
 ,CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'  
 ,@Custnumber  
 ,@CustName  
 ,'1'  
 ,'2020V001-MAPPER')  
  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
   
     
/******************************************************************    
 Fill Demo with WorkStateProvince from dataiogeneric200   
 ******************************************************************/              
  SET @varLogMsg = 'UpdateDemo'  
  
update  Demo  
SET Demo.WorkStateProvince = Gen.Field7     
from dataiotcsdemo demo  
inner join dataiogeneric_200 Gen  
   ON   gen.mapjobid = @intJobID   
    AND gen.field1 = demo.employeeid  
 WHERE demo.mapjobid  = @intJobID    
    AND demo.mapdirectionflag = 0  
    AND demo.maperrorcode is null  
  
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
 /******************************************************************    
 Fill FMLA2 with Data from dataiogeneric200   
 ******************************************************************/              
  SET @varLogMsg = 'UpdateFMLA2'  
  
update  FMLA2  
SET FMLA2.ManagerFirstName = Gen.Field4,   
    FMLA2.ManagerLastName  = Gen.Field5,   
	FMLA2.ManagerEmail     = Gen.Field6  
from dataiotcsFMLA2 FMLA2  
inner join dataiogeneric_200 Gen  
   ON   gen.mapjobid = @intJobID   
    AND gen.field1 = FMLA2.employeeid  
 WHERE FMLA2.mapjobid  = @intJobID    
    AND FMLA2.mapdirectionflag = 0  
    AND FMLA2.maperrorcode is null  
  
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/* Per TASK0592312 the following 2 queries are being comment out.
   /******************************************************************  
 Error FMLA2 for BusinessUnit of EJM-2 
 ******************************************************************/            
  SET @varLogMsg = 'Error FMLA2'

update  FMLA2
SET FMLA2.maperrorcode = '99' 
from dataiotcsFMLA2 FMLA2
inner join dataiogeneric_200 Gen
   ON   gen.mapjobid = @intJobID
    AND gen.field1 = FMLA2.employeeid 
    AND gen.field8 = 'EJM-2'
 WHERE FMLA2.mapjobid  = @intJobID  
    AND FMLA2.mapdirectionflag = 0
    AND FMLA2.maperrorcode is null


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 /******************************************************************  
 Error FMLA1 for BusinessUnit of EJM-2 
 ******************************************************************/            
  SET @varLogMsg = 'Error FMLA1'

update  FMLA1
SET FMLA1.maperrorcode = '99' 
from dataiotcsFMLA1 FMLA1
inner join dataiogeneric_200 Gen
   ON   gen.mapjobid = @intJobID 
    AND gen.field8 = 'EJM-2'
    AND gen.field1 = FMLA1.employeeid
 WHERE FMLA1.mapjobid  = @intJobID  
    AND FMLA1.mapdirectionflag = 0
    AND FMLA1.maperrorcode is null


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

 End of commented out code */
   
  
 /*****************************************************************************    
 Error out Trailers and create a new one    
 ******************************************************************************/    
 Set @varLogMsg = 'Error out Trailers and Create new'    
     
 Update TRL     
  Set TRL.mapErrorCode = 99    
 From DataIOTCSTrailer TRL    
  Inner Join mapEmployers me        
     on me.mapEmployersID = @intClientID     
     WHERE TRL.mapJobID = @intJobID       
     AND TRL.mapDirectionFlag = 0      
    
    
 Insert Into DataIOTCSTrailer (    
  mapDataChangeDate,    
  mapJobID,    
  mapJobRunLogID,    
  mapDirectionFlag,    
  mapSystemID,    
  mapClientID,    
  RecordType,    
  CustomerNumber  )    
 Values (    
  GetDate (),    
  @intJobID,    
  @intJobRunLogID,    
  0,    
   @intSystemID,    
  @intClientID,    
  '99',    
 @CustNumber)    
    
    
       
 EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                    
     
      
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
--*****      
      
 End Try    
     
 Begin Catch    
     
 --Get the SP Name from the SysObjects Table    
 Select @varSPName = Name    
 From SysObjects    
 Where ID = @@PROCID    
    
 -- Store the Error Message in the var    
 Select @varMessage =    
 Case @intError    
  When 10 Then 'Error at ' + @varLogMsg    
  Else 'General Error at #' + Cast(@intError as varchar)    
 End    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 /*************************************************************************    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0    
 RaisError (@varMessage, 16, 1)    
    
 End Catch    
     
End    
    
	go
dba.stagetodbo
go