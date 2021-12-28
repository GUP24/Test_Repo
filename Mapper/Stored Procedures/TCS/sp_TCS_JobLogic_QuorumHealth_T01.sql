Create Procedure stage.sp_TCS_JobLogic_QuorumHealth_T01 (
 @intClientID as int,  
 @intJobID as int,  
 @intSystemID as int,  
 @intJobRunLogID as int,  
 @intTestMode as int,  
 @intAuditMode as int,  
 @intTrackChanges as int)  
  
As Begin  
  
 /******************************************************************  
 Purpose : This Proc will run job-specific logic for the TCS feed for Quorum Health
  
 Inputs : ClientID  
 JobID  
 TestMode  
 AuditMode  
 TrackChanges  
  
 Returns : None  
  
 Authors : Rachel Farris June 23, 2020   
  
 History :  
 RRF-06/23/2020 - TASK0412660 -  Converting Business Rules to Stored Proc
								 Converting Community Health TCS file to US ADI layout
     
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

  
 SET @intClientID = 22205 
 SET @intJobID = 6283 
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
  Update Coverage Employee Post Tax Contribution
  RRF - Added mapdirectionflag to where cause check from original Business rule
  ******************************************************************/            
  SET @varLogMsg = 'UpdateCovEEPost'            
     
       
    Update COV  
	Set COV.EmployeePostTaxContribution = RIGHT('000000' + COV.EmployeePostTaxContribution,6)
	,COV.EffectiveDateofEmployeeCoverage = 
	   CASE
	      WHEN CONVERT(varchar, CAST(COV.EffectiveDateofEmployeeCoverage as datetime),112) < '20190101' 
		  THEN '01/01/2019'      
		  ELSE COV.EffectiveDateofEmployeeCoverage     
	   END  
	From DataIOTCSCoverage COV  
	Where COV.mapJobID = @intJobID  
	  AND COV.mapErrorCode is NULL
	  AND COV.mapdirectionflag = 0 

            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   



  
 

  /******************************************************************  
  updates the FMLA2 records that are still ‘099999’ to JDC.Field2 
  when the report group from the input (direction 1) record matches JDC.Field1
 ******************************************************************/            
  SET @varLogMsg = 'UpdateRptGrpFromMapping'
            
  Update FML0  
  Set FML0.ReportingGroup = JDC.Field2  
  From DataIOTCSFMLA2 FML0  
  Inner Join mapJobDataConfig JDC   
		  On JDC.mapJobDataConfigDetailID = 225
		 AND JDC.ActiveConfiguration = 1    
		 AND JDC.Field1 = FML0.ReportingGroup  
  Where FML0.mapJobID = @intJobID   
         AND FML0.mapDirectionFlag = 0   
         AND FML0.mapActionCode = 'US'  
		 AND FML0.mapErrorCode is NULL

    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


 /******************************************************************  
--Update Reporting Group to '000027' when a matching Coverage record is found for the FMLA2 record
--CHS doesn't have coverage records
--BS has coverage records
--QHR hasn't yet been loaded at the time this BR runs but has been loaded now for stored proc
--Code updates CHS reporting group (out direction) FMLA2 records if 
--a Coverage row exists for BS for division '0027' (in direction)
--RRF - modified to update US instead of CHS if BS for division 27 exists
--Moving this to execute after original update of reporting group from jdc
 ******************************************************************/            
  SET @varLogMsg = 'UpdateRptGrpFromCov'            
  Update FML2  
  Set FML2.ReportingGroup = '000027'  
  From DataIOTCSFMLA2 FML2
   Inner Join DataIOTCSCoverage COV   
	        On COV.mapJobID = FML2.mapJobID    
		   AND COV.EmployeeID = FML2.EmployeeID
		   AND COV.mapDirectionFlag = 1  
  Where FML2.mapJobID = @intJobID
   AND FML2.mapDirectionFlag = 0
	AND COV.Division = '0027'
	AND FML2.mapErrorCode is NULL
    AND FML2.mapactioncode = 'US'
	            
    Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
  
/******************************************************************  
errors out the Demo record from the BS file and there is a match with the Comm. Health file 
This has now changed to error demo when there is a match on US file
 ******************************************************************/            
  SET @varLogMsg = 'ErrBSDemo'
            
	UPDATE D    
	SET D.mapErrorCode = 99  
	From DataIOTCSDemo D  
	WHERE D.mapJobID = @intJobID
      AND D.mapDirectionFlag = 0
      AND D.mapactioncode is NULL  
	  AND exists (select D2.Employeeid 
	                from DataIOTCSDemo D2
				   where mapJobID = @intJobID
	                 AND D2.mapDirectionFlag = 0
					 AND D2.EmployeeID = D.employeeID
					 AND D2.mapactioncode = 'US'
					 AND D2.Maperrorcode is Null)
	     
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
errors out the BS Demo records created by DM when there is a QHR Demo record

 ******************************************************************/            
  SET @varLogMsg = 'ErrQHRDemo'
	UPDATE D		
	SET D.mapErrorCode = 99  
	From DataIOTCSDemo D  
	WHERE D.mapJobID = @intJobID
	  AND D.mapDirectionFlag = 0
	  AND D.MapActionCode is Null 
	  	  AND exists (select D2.Employeeid from DataIOTCSDemo D2 
				   where mapJobID = @intJobID
				AND D2.mapDirectionFlag = 0
				And D2.Mapactioncode = 'QHR'
			    And D2.EmployeeID = D.EmployeeID
				AND D2.mapErrorCode is NULL)

	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  



 /******************************************************************  
 Removes Map Action Code from Demo
 ******************************************************************/            
 
 SET @varLogMsg = 'Update Demo MapActionCode'
	Update DEMO
	Set DEMO.MapactionCode = Null
	From DataIOTCSDEMO DEMO  
	Where DEMO.mapJobID = @intJobID  
	  AND DEMO.mapDirectionFlag = 0  
	  AND DEMO.mapErrorCode is NULL
    
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

 /******************************************************************  
 Removes Map Action Code from FMLA1
 ******************************************************************/            
 
 SET @varLogMsg = 'Update FMLA1 MapActionCode'
Update FMLA
	  Set FMLA.MAPActionCode = NULL   
		 From DataIOTCSFMLA1 FMLA  
	  Where mapJobID = @intJobID  
	    AND FMLA.mapDirectionFlag = 0  
		AND FMLA.mapErrorCode is NULL 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
 Removes Map Action Code from FMLA2
 ******************************************************************/            
 
 SET @varLogMsg = 'Update FMLA2 MapActionCode'
Update FMLA
	  Set FMLA.MAPActionCode = NULL   
		 From DataIOTCSFMLA2 FMLA  
	  Where mapJobID = @intJobID  
	    AND FMLA.mapDirectionFlag = 0  
		AND FMLA.mapErrorCode is NULL 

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
