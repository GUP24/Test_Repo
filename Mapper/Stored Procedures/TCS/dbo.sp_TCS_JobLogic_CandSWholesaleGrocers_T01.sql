 Create Procedure stage.sp_TCS_JobLogic_CandSWholesaleGrocers_T01 (  
 @intClientID as int,    
 @intJobID as int,    
 @intSystemID as int,    
 @intJobRunLogID as int,    
 @intTestMode as int,    
 @intAuditMode as int,    
 @intTrackChanges as int)    
    
As Begin    
    
 /******************************************************************    
 Purpose : This Proc will run job-specific logic for the TCS feed for CandSWholesaleGrocers
    
 Inputs : ClientID    
 JobID    
 TestMode    
 AuditMode    
 TrackChanges    
    
 Returns : None    
    
 Authors : Rachel Farris November 30, 2021 
 History :    
 RRF-11/30/2021 - TASK0591713  New Mapper Job for CandSWholesaleGrocers 

       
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
  
    
 SET @intClientID = 22308 
 SET @intJobID = 8086
 SET @intJobRunLogID = -1    
 SET @intTestMode = 1    
 SET @intAuditMode = 0    
 SET @intTrackChanges = 0    
  
 */    
     
 Set @varStoredProc = 'sp_TCS_JobLogic_CandSWholesaleGrocers_T01'    
    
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
  

 /******************************************************************  
  Update Header  
  ******************************************************************/            
  SET @varLogMsg = 'Error out original Header'            
     
       
    Update HDR     
    Set MapErrorCode = '99'     
    From DataIOTCSHeader HDR     
     WHERE HDR.mapJobID = @intJobID     
     AND HDR.mapDirectionFlag = 0     
     AND HDR.mapActionCode is Null  
  
            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
    
  /******************************************************************  
  Update Header - map action code  
  ******************************************************************/            
  SET @varLogMsg = 'Update Map Action Code - Header'            
     
       
    Update HDR     
    Set Mapactioncode = Null     
    From DataIOTCSHeader HDR     
     WHERE HDR.mapJobID = @intJobID   
	 and HDR.mapclientid = @intclientid
	 and HDR.CustomerNumber = @CustNumber   
     AND HDR.mapDirectionFlag = 0     
     AND HDR.mapActionCode = 'DM'  
  
            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   



	    
 /******************************************************************    
Update Demo record for client file 
 ******************************************************************/              
  SET @varLogMsg = 'Update Client File Demo record'  
  

		    
      update  CSW
        SET CSW.WorkStateProvince = BF.WorkStateProvince,
		    CSW.EmployeeTobaccoUse = BF.EmployeeTobaccoUse,
			CSW.SpouseDateofBirth = BF.SpouseDateofBirth
		from dataiotcsDemo CSW
		inner join dataiotcsdemo BF
		   on BF.mapjobid = 8086
		   and BF.mapClientID = CSW.mapClientID
		   and BF.Customernumber = CSW.Customernumber
		   and bf.mapdirectionflag = 0
		   and bf.employeeid = csw.employeeid
		   and BF.maperrorcode is null
		   and BF.mapactioncode is Null
		WHERE CSW.mapjobid  = 8086
		  and CSW.mapclientid = @intclientid
		  and CSW.CustomerNumber = @CustNumber 
	      AND CSW.mapdirectionflag = 0  
          AND CSW.maperrorcode is null
		  and CSW.mapactioncode = 'CSW'
	
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
  
 
 	    
 /******************************************************************    
Error Benefit Focus Demo Record if matching Client record exists
 ******************************************************************/              
  SET @varLogMsg = 'Update Benefit Focus Demo record'  
  		    
      update  Demo
        SET Demo.MapErrorCode = '99'
		from dataiotcsDemo Demo
		inner join dataiotcsdemo CSW
		   on CSW.mapjobid = 8086
		   and CSW.mapClientID = Demo.mapClientID
		   and CSW.Customernumber = Demo.Customernumber
		   and CSW.mapdirectionflag = 0
		   and CSW.employeeid = demo.employeeid
		   and CSW.maperrorcode is null
		   and CSW.mapactioncode = 'CSW'
		WHERE DEMO.mapjobid  = 8086
		  and DEMO.mapclientid = @intclientid
		  and DEMO.CustomerNumber = @CustNumber 
	      AND DEMO.mapdirectionflag = 0  
          AND DEMO.maperrorcode is null
		  and DEMO.mapactioncode is null
	
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)    
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

  /******************************************************************  
  Update Demo - map action code  
  ******************************************************************/            
  SET @varLogMsg = 'Update Map Action Code - Demo'            
     
       
    Update Demo     
    Set Mapactioncode = Null     
    From DataIOTCSDemo Demo     
     WHERE Demo.mapJobID = @intJobID   
	 and Demo.mapclientid = @intclientid
	 and Demo.CustomerNumber = @CustNumber   
     AND Demo.mapDirectionFlag = 0     
   	 and Demo.Maperrorcode is null  
  
            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
    /******************************************************************  
  Update Division on Coverage for product 0008 from Benefit Focus file where division = 0469  
  ******************************************************************/            
  SET @varLogMsg = 'Update Division on coverage for product 0008'            
     
       
    Update CSW
    Set CSW.Division = BF.Division    
    From DataIOTCSCoverage CSW
	inner join dataiotcscoverage BF
	  on BF.mapjobid = @intJobID
	  and BF.mapClientID = CSW.mapClientID
	  and BF.Customernumber = CSW.Customernumber 
	  and BF.EmployeeID = CSW.EmployeeID
	  and BF.Product = '0469'  
	  and BF.MapDirectionFlag = 0
	  and BF.MapErrorCode is null
	   
     WHERE CSW.mapJobID = @intJobID   
	 and CSW.mapclientid = @intclientid
	 and CSW.CustomerNumber = @CustNumber   
     AND CSW.mapDirectionFlag = 0     
     AND CSW.Product = '0008' 
	 and CSW.Maperrorcode is null  
	 and csw.mapactioncode = 'CSW'
  
            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
  Update Coverage - map action code  
  ******************************************************************/            
  SET @varLogMsg = 'Update Map Action Code - Coverage'            
     
       
    Update Cov     
    Set Cov.Mapactioncode = Null     
    From DataIOTCSCoverage Cov     
     WHERE Cov.mapJobID = @intJobID   
	 and Cov.mapclientid = @intclientid
	 and Cov.CustomerNumber = @CustNumber   
     AND Cov.mapDirectionFlag = 0     
   	 and Cov.Maperrorcode is null  
  
            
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