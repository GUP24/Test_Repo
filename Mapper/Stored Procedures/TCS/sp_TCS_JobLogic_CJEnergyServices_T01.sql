Create Procedure stage.sp_TCS_JobLogic_CJEnergyServices_T01 (
 @intClientID as int,  
 @intJobID as int,  
 @intSystemID as int,  
 @intJobRunLogID as int,  
 @intTestMode as int,  
 @intAuditMode as int,  
 @intTrackChanges as int)  
  
As Begin  
  
 /******************************************************************  
 Purpose : This Proc will run job-specific logic for the TCS feed for CjEnergy  
  
 Inputs : ClientID  
 JobID  
 TestMode  
 AuditMode  
 TrackChanges  
  
 Returns : None  
  
 Authors : Rachel Farris January 29, 2020 TASK0393698  
 	
 	   Gopala (Modified per TASK0440427) 7/7/2020
 	   		Replaced EmployeeTaxpayerID with EmployeeID in the EmployeeTobaccoUse logic
 	   
  
 History :   
     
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
  
 /*  
 Declare @intClientID int  
 Declare @intJobID int  
 Declare @intJobRunLogID int  
 Declare @intTestMode int  
 Declare @intAuditMode int  
 Declare @intTrackChanges int  
  
 SET @intClientID = 22246  
 SET @intJobID = 7040  
 SET @intJobRunLogID = -1  
 SET @intTestMode = 1  
 SET @intAuditMode = 0  
 SET @intTrackChanges = 0  
 */  
   
 Set @varStoredProc = 'sp_TCS_JobLogic_CJEnergyServices_T01'  
  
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
  Update Header  
  ******************************************************************/            
  SET @varLogMsg = 'Error out original Header'            
     
       
    Update HDR     
    Set MapErrorCode = '99'     
    From DataIOTCSHeader HDR     
    Inner Join mapEmployers me      
     on me.mapEmployersID = @intClientID   
     WHERE HDR.mapJobID = @intJobID     
     AND HDR.mapDirectionFlag = 0     
     AND HDR.mapActionCode is Null  
  
            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
   /*****************************************************************************  
         Update Demo record Employee ID for all records
   ******************************************************************************/  
   Set @varLogMsg = 'Update Demo Fields'  
                 
   update demo  
     Set
	  demo.employeeid = REPLACE(LTRIM(REPLACE(Demo.employeeid, '0', ' ')), ' ', '0')
    From DataIOTCSDemo Demo    
     WHERE demo.mapJobID = @intJobID  
        AND demo.mapclientid = @intClientID     
     AND demo.mapDirectionFlag = 0     
        and demo.maperrorcode is Null  
     
   Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
       
       
     
      
  /*****************************************************************************  
         Error Duplicate Demo records  
   ******************************************************************************/  
   Set @varLogMsg = 'Error out Duplicate Demos'  
                 
   update demo  
        Set Demo.MapErrorCode = '99'     
    From DataIOTCSDemo Demo    
       WHERE demo.mapJobID = @intJobID  
        AND demo.mapclientid = @intClientID     
     AND demo.mapDirectionFlag = 0     
     AND demo.mapErrorCode is NULL  
     AND demo.mapactioncode is Null  
    AND EXISTS (Select Demo1.EmployeeID from DataIOTCSDemo Demo1  
    Where Demo1.mapJobID = Demo.mapJobID   
    AND Demo1.EmployeeID = Demo.EmployeeID   
    AND Demo1.mapDirectionFlag = 0   
    AND Demo1.mapErrorCode IS NULL  
    AND Demo1.mapactioncode = 'Keep')    
  
  
   Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
  /*****************************************************************************  
         Update Demo records For EmployeeTobaccoUSe
   ******************************************************************************/  
   Set @varLogMsg = 'Update Demo Fields'  
                 
   update demo  
        Set Demo.EmployeeTobaccoUse =   
     Case   
      When Upper(DG300.Field4) = 'YES' Then 'Y'  
      When Upper(DG300.Field4) = 'NO' Then 'N'  
      Else DG300.Field4  
     END 
    From DataIOTCSDemo Demo    
       Inner Join Dataiogeneric_300  DG300  
     on  DG300.mapJobID = Demo.mapJobID   
     AND Demo.EmployeeID = REPLACE(LTRIM(REPLACE(DG300.Field1, '0', ' ')), ' ', '0')  --replaced EmployeeTaxpayerID with EmployeeID TASK0440427
    WHERE demo.mapJobID = @intJobID  
        AND demo.mapclientid = @intClientID     
     AND demo.mapDirectionFlag = 0     
        and demo.maperrorcode is Null  
     
   Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
       
         

  
  
  /****************************************************************************  
   Remove Leading Zeros from Coverage Employee ID  
   ****************************************************************************/  
   Set @varLogMsg = 'Remove leading zeros from Coverage Employee ID'  
  
    update COV  
    set COV.employeeid = REPLACE(LTRIM(REPLACE(COV.employeeid, '0', ' ')), ' ', '0') 
    from DataIOTcsCoverage COV  
    where COV.mapjobid = @intJobID  
      and COV.mapclientid = @intClientID  
      and COV.mapdirectionflag = 0  
      and COV.mapErrorCode is Null    
        
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
   
   /****************************************************************************  
   Update Post tax contribution on Benefit Focus TCS formatted file 
   ****************************************************************************/  
   Set @varLogMsg = 'Update Post Tax Contribution'  
  
    update COV  
    set COV.EmployeePostTaxContribution = '100000'
    from DataIOTcsCoverage COV  
    where COV.mapjobid = @intJobID  
      and COV.mapclientid = @intClientID  
      and COV.mapdirectionflag = 0  
      and COV.mapErrorCode is Null
	  and COV.mapActionCode is Null    
        
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
  /****************************************************************************  
   Remove Map Action Code from Header  
   ****************************************************************************/  
   Set @varLogMsg = 'Remove Map Action Code from Header'  
  
    update header  
    set header.mapactioncode = Null  
    from DataIOTcsHeader header  
    where header.mapjobid = @intJobID  
      and header.mapclientid = @intClientID  
      and header.mapdirectionflag = 0  
      and header.mapErrorCode is Null    
        
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
  /****************************************************************************  
   Remove Map Action Code from Demo  
   ****************************************************************************/  
   Set @varLogMsg = 'Remove Map Action Code from Demo'  
  
    update demo  
    set demo.mapactioncode = Null  
    from DataIOTcsDemo demo  
    where demo.mapjobid = @intJobID  
      and demo.mapclientid = @intClientID  
      and demo.mapdirectionflag = 0  
      and demo.mapErrorCode is Null    
        
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

  /****************************************************************************  
   Remove Map Action Code from Coverage 
   ****************************************************************************/  
   Set @varLogMsg = 'Remove Map Action Code from Coverage'  
  
    update COV  
    set COV.mapactioncode = Null  
    from DataIOTcsCoverage COV  
    where COV.mapjobid = @intJobID  
      and COV.mapclientid = @intClientID  
      and COV.mapdirectionflag = 0  
      and COV.mapErrorCode is Null    
        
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
