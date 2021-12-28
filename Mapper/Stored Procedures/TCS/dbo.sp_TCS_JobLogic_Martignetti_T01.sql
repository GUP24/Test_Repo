Create Procedure stage.sp_TCS_JobLogic_Martignetti_T01 (
 @intClientID as int,  
 @intJobID as int,  
 @intSystemID as int,  
 @intJobRunLogID as int,  
 @intTestMode as int,  
 @intAuditMode as int,  
 @intTrackChanges as int)  
  
As Begin  
  
 /******************************************************************  
 Purpose : This Proc will run job-specific logic for the TCS feed for Martignetti
  
 Inputs : ClientID  
 JobID  
 TestMode  
 AuditMode  
 TrackChanges  
  
 Returns : None  
  
 Authors : Rachel Farris March 24, 2021
 History :  
 RRF-04/24/2021 - TASK0511267 - Create Stored Proc from Business Rules
     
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

  
 SET @intClientID = 22144 
 SET @intJobID = 7529
 SET @intJobRunLogID = -1  
 SET @intTestMode = 1  
 SET @intAuditMode = 0  
 SET @intTrackChanges = 0  

 */  
   
 Set @varStoredProc = 'sp_TCS_JobLogic_Martignetti_T01'  
  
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
--- First error out Paylocity records with matchimng bSwift
--UpdatePLDemo, BR 1000028854, ProcessOrder 1700
 ******************************************************************/            
  SET @varLogMsg = 'ErrPaylocityDemo with Matching Bswift'
    
	   Update D1
		Set D1.mapErrorCode = '99'
		From DataIOTCSDemo D1
		Where D1.mapJobID = @intJobID
			AND D1.mapActionCode = 'PAYLOCITY'
			AND D1.mapDirectionFlag = 0
			AND EXISTS (Select D2.EmployeeID 
				from DataIOTCSDemo D2
				Where D2.mapJobID = @intJobID
				  AND D2.mapActionCode IS NULL
				  AND D2.mapDirectionFlag = 0
				  AND D2.EmployeeID = D1.EmployeeID)     
	     
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
 


 /******************************************************************  
  --- Null MapActionCode on Demo
 
 ******************************************************************/            
   SET @varLogMsg = 'Null MapActionCode on Demo'

	UPDATE D3
	Set D3.mapActionCode = NULL
	From DataIOTCSDemo D3
	Where D3.mapJobID = @intJobID
		AND D3.mapActionCode is NOT NULL
		AND D3.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
 
 /******************************************************************  
   UpdateFMLA2, 1000028935, 1800
   First error out Paylocity FMLA records that were created by 
   DM due to addtional Demo record
 
 ******************************************************************/            
   SET @varLogMsg = 'Error Policy FMLA Records'

		Update F1
		Set F1.mapErrorCode = '99'
		From DataIOTCSFMLA2 F1
		Where F1.mapJobID = @intJobID
		AND F1.mapActionCode = 'PAYLOCITY'
		AND F1.mapDirectionFlag = 0
		AND EXISTS (Select F2.EmployeeID 
				from DataIOTCSFMLA2 F2
				Where F2.mapJobID = @intJobID
		          AND F2.mapActionCode IS NULL
			      AND F2.mapDirectionFlag = 0
			      AND F2.EmployeeID = F1.EmployeeID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
 
 /******************************************************************  
   --- Then make mapActionCode NULL to allow FileCreator to work as usual
 
 ******************************************************************/            
   SET @varLogMsg = 'Set mapActionCode to Null on FMLA2'

		
	UPDATE F3
	Set F3.mapActionCode = NULL
	From DataIOTCSFMLA2 F3
	Where F3.mapJobID = @intJobID
		AND F3.mapActionCode is NOT NULL
		AND F3.mapDirectionFlag = 0
		AND F3.mapErrorCode IS NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
 
 /******************************************************************  
  	--UpdateDemoEEID, 1000029130, 2000
 
 ******************************************************************/            
   SET @varLogMsg = 'Update Demo EEID'

		

		Update D
			Set D.EmployeeID = G.Field4,
				D.EmployeeIDType = 'EEID',
				D.Occupation = G.Field19
			From DataIOTCSDemo D
			Left Join DataIOGeneric_200 G
				On G.mapJobID = @intJobID
					and Replace(G.Field3, '-','') = D.EmployeeID
			Where D.mapJobID = @intJobID
				and D.mapDirectionFlag = 0
				and D.mapErrorCode is NULL
				and G.Field3 IS NOT NULL

	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
 



 /******************************************************************  
  UpdateFMLA2, 1000028935, 1800
  First error out Paylocity FMLA records that were creeated by DM
  due to addtional Demo record  
 ******************************************************************/            
   SET @varLogMsg = 'Error Paylocity FMLA2 records'

		Update F1
		Set F1.mapErrorCode = '99'
			From DataIOTCSFMLA2 F1
			Where F1.mapJobID = @intJobID
			  AND F1.mapActionCode = 'PAYLOCITY'
			  AND F1.mapDirectionFlag = 0
			  AND EXISTS (Select F2.EmployeeID 
			    from DataIOTCSFMLA2 F2
				Where F2.mapJobID = @intJobID
				  AND F2.mapActionCode IS NULL
			      AND F2.mapDirectionFlag = 0
			      AND F2.EmployeeID = F1.EmployeeID)	
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
--- Then make mapActionCode NULL to allow FileCreator to work as usual
 ******************************************************************/            
   SET @varLogMsg = 'Null MapactionCode on FMLA2'


		UPDATE F3
		Set F3.mapActionCode = NULL
		From DataIOTCSFMLA2 F3
		Where F3.mapJobID = @intJobID
			AND F3.mapActionCode is NOT NULL
			AND F3.mapDirectionFlag = 0
			AND F3.mapErrorCode IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/******************************************************************  
--UpdateDemoEEID, 1000029130, 2000
 ******************************************************************/            
   SET @varLogMsg = 'Update Demo EEID'

	Update D
		Set D.EmployeeID = G.Field4,
			D.EmployeeIDType = 'EEID',
			D.Occupation = G.Field19
		From DataIOTCSDemo D
		Left Join DataIOGeneric_200 G
			On G.mapJobID = @intJobID
			and Replace(G.Field3, '-','') = D.EmployeeID
		Where D.mapJobID = @intJobID
			and D.mapDirectionFlag = 0
			and D.mapErrorCode is NULL
			and G.Field3 IS NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  



/******************************************************************  
--UpdateCoverageEEID, 1000029131, 2100
 ******************************************************************/            
   SET @varLogMsg = 'Update Coverage EEID'



	Update C
		Set C.EmployeeID = G.Field4
		From DataIOTCSCoverage C
		Left Join DataIOGeneric_200 G
			On G.mapJobID = @intJobID
				and Replace(G.Field3, '-','') = C.EmployeeID
		Where C.mapJobID = @intJobID
			and C.mapDirectionFlag = 0
			and C.mapErrorCode is NULL
			and G.Field3 IS NOT NULL


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/******************************************************************  
--UpdateDeductionEEID, 1000029132, 2200
 ******************************************************************/            
   SET @varLogMsg = 'Update Deduction EEID'


		Update D
		Set D.EmployeeID = G.Field4
		From DataIOTCSDeduction D
		Left Join DataIOGeneric_200 G
			On G.mapJobID = @intJobID
				and Replace(G.Field3, '-','') = D.EmployeeID
		Where D.mapJobID = @intJobID
			and D.mapDirectionFlag = 0
			and D.mapErrorCode is NULL
			and G.Field3 IS NOT NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
--UpdateFMA1EEID, 1000029133, 2300
 ******************************************************************/  
 SET @varLogMsg = 'Update FMLA1 EEID'

	Update F1
		Set F1.EmployeeID = G.Field4
		From DataIOTCSFMLA1 F1
		Left Join DataIOGeneric_200 G
			On G.mapJobID = @intJobID
			and Replace(G.Field3, '-','') = F1.EmployeeID
		Where F1.mapJobID = @intJobID
		  and F1.mapDirectionFlag = 0
		  and F1.mapErrorCode is NULL
		  and G.Field3 IS NOT NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/******************************************************************  
--UpdateFMA2EEID, 1000029134, 2400
 ******************************************************************/  
 SET @varLogMsg = 'Update FMLA2 EEID'

	Update F2
		Set F2.EmployeeID = G.Field4
	From DataIOTCSFMLA2 F2
	Left Join DataIOGeneric_200 G
		On G.mapJobID = @intJobID
			and Replace(G.Field3, '-','') = F2.EmployeeID
	Where F2.mapJobID = @intJobID
		and F2.mapDirectionFlag = 0
		and F2.mapErrorCode is NULL
		and G.Field3 IS NOT NULL
	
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