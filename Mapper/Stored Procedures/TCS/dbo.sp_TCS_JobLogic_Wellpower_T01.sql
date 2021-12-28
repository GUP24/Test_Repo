 Create Procedure stage.sp_TCS_JobLogic_Wellpower_T01 (  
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
    
 Authors : Rachel Farris June 21, 2021 
 History :    
 RRF-06/21/2021 - TASK0539644  New Mapper Job for Wellpower 
 Jay 7/22/2021 - Per TASK0539644 change in specs I have defulted The HoursWorkedInPast12Months to 
        125000 so employees not on the spreadsheet will have this value raqther than 0.
       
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
  
    
 SET @intClientID = 22295  
 SET @intJobID = 7920  
 SET @intJobRunLogID = -1    
 SET @intTestMode = 1    
 SET @intAuditMode = 0    
 SET @intTrackChanges = 0    
  
 */    
     
 Set @varStoredProc = 'sp_TCS_JobLogic_Wellpower_T01'    
    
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
 Create a new header    
 ******************************************************************************/    
 Set @varLogMsg = 'Create new header'    
 
    
    
      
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
 ,'2021V001-MAPPER')  
  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
     
 /******************************************************************    
 Default hours worked to 0   
 ******************************************************************/              
  SET @varLogMsg = 'Default Hours worked on fmla2'  
  
  update  FMLA2
        SET FMLA2.HoursWorkedInPast12Months = '125000'
		---SET FMLA2.HoursWorkedInPast12Months = '000000'  Jay 7/22/2021 
		from dataiotcsFMLA2 FMLA2  
		WHERE FMLA2.mapjobid  = @intJobID    
	      AND FMLA2.mapdirectionflag = 0  
          AND FMLA2.maperrorcode is null  
  
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
  
 /******************************************************************    
 Fill FMLA2 with Data from dataiogeneric200   
 ******************************************************************/              
  SET @varLogMsg = 'UpdateFMLA2'  
  
  update  FMLA2  
		SET FMLA2.HoursWorkedInPast12Months = Gen.Field4   
		from dataiotcsFMLA2 FMLA2  
		inner join dataiogeneric_200 Gen  
			ON   gen.mapjobid = @intJobID   
			AND gen.field1 = FMLA2.employeeid  
		WHERE FMLA2.mapjobid  = @intJobID    
	      AND FMLA2.mapdirectionflag = 0  
          AND FMLA2.maperrorcode is null  
  
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

  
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