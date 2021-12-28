Create Procedure stage.sp_TCS_JobLogic_MnTBank_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for M&T Bank

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Rachel Farris January 12, 2018 TASK0215087

	History : R. Farris  December 19, 2018  TASK0305607
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
        Declare	@dteRunDate as datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22076
	SET @intJobID = 5615
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MnTBank_T01'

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
		Insert Coverage Rows for Product 0008 from product 0470
		******************************************************************/          
		SET @varLogMsg = 'Insert Coverage Records for product 0008'          
		 
		 		
		 	Insert Into DataIOTCSCoverage (
		 		mapDataChangeDate,
		 		mapJobID,
		 		mapJobRunLogID,
		 		mapDirectionFlag,
		 		mapSystemID,
		 		mapClientID,
		 		RecordType,
		 		CustomerNumber,
		 		EmployeeID,
		  		Product,
		 		Policy,
		 		Division,
		 		PolicyEligibilityGroupClass,
		 		Choice,
		 		EffectiveDateofEmployeeCoverage,
		 		CoverageTerminationDate,
		 		Earnings,
		 		EarningsPeriod,
		 		EmployeePostTaxContribution)
		 	Select Distinct
		 		GetDate (),
		 		@intJobID,
		 		@intJobRunLogID,
		 		0,
		 		@intSystemID,
		 		@intClientID,
		 		'03',
		 		Cov.CustomerNumber,
		 		Cov.EmployeeID,						-- EmployeeID
		 		'0008'	,							-- Product
		 		'00702001',							-- Policy,
		 		'0004',								-- Division
		 		Cov.PolicyEligibilityGroupClass,	-- PolicyEligibilityGroupClass,
		 		'01',								-- Choice,
		 		 CASE             --EffectiveDateofEmployeeCoverage                    
					WHEN DateDiff(d, Convert(DateTime,'01/01/2018'), 
						 Convert(DateTime,cov.effectivedateofEmployeeCoverage)) > 0                    
					   THEN cov.EffectiveDateofEmployeeCoverage                      
					ELSE '01/01/2018'                    
				END,
				cov.CoverageTerminationDate,		-- EffectiveDateofEmployeeCoverage,
		 		Cov.Earnings, 						-- Earnings,
		 		Cov.EarningsPeriod, 				-- EarningsPeriod,
		 		Cov.EmployeePostTaxContribution		-- EmployeePostTaxContribution
		 	From DataIOTCSCoverage Cov
		 		Where Cov.mapJOBID = @IntJobId 
		 		  and Cov.mapDirectionFlag = 1
		 		  and Cov.Product = '0470'
		
		 		  
		 	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		 
		 
			/******************************************************************
		 	Change Product 0470 to product 0469
		 	******************************************************************/         
		 	SET @varLogMsg = 'Change Coverage Records for product 0470 to product 0469'          
		 		 
		
		  		Update  cov2
				set cov2.product = '0469'
				from dataiotcscoverage cov2
				where cov2.mapjobid = @intJobID 
				  and cov2.mapdirectionflag = 0
				  and cov2.product = '0470' 
		
		 		  
		 		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
		/*RFarris 12/19/2018 Begin TASK0305607 */
		/******************************************************************
		 	Update Demo EmployeeID to 7 digits, prefix with 0's
		 	******************************************************************/         
		 	SET @varLogMsg = 'Update Demo Employee ID'          
		 		 
						
				Update  Demo
				set Demo.EmployeeID = Right('00' + Demo.EmployeeID,7)
				from dataiotcsdemo Demo
				where Demo.mapjobid = @intJobID
				  and Demo.mapdirectionflag = 0
				  		  	
		 		  
		 		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
		
		 /******************************************************************
		 	Update Coverage EmployeeID to 7 digits, prefix with 0's
		 	******************************************************************/         
		 	SET @varLogMsg = 'Update Coverage Employee ID'          
		 		 
						
				Update  cov
				set cov.EmployeeID = Right('00' + Cov.EmployeeID,7)
				from dataiotcscoverage cov
				where cov.mapjobid = @intJobID
				  and cov.mapdirectionflag = 0
				  		  	
		 		  
		 		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

			/******************************************************************
		 	Update FMLA1 EmployeeID to 7 digits, prefix with 0's
		 	******************************************************************/         
		 	SET @varLogMsg = 'Update FMLA1 Employee ID'          
		 		 
						
				Update  FMLA1
				set FMLA1.EmployeeID = Right('00' + FMLA1.EmployeeID,7)
				from dataiotcsfmla1 FMLA1
				where FMLA1.mapjobid = @intJobID
				  and FMLA1.mapdirectionflag = 0
				  		  	
		 		  
		 		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


			/******************************************************************
		 	Update FMLA2 EmployeeID to 7 digits, prefix with 0's
		 	******************************************************************/         
		 	SET @varLogMsg = 'Update FMLA2 Employee ID'          
		 		 
						
				Update  FMLA2
				set FMLA2.EmployeeID = Right('00' + FMLA2.EmployeeID,7)
				from dataiotcsfmla2 FMLA2
				where FMLA2.mapjobid = @intJobID
				  and FMLA2.mapdirectionflag = 0
				  		  	
		 		  
		 		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


		/*RFarris 12/19/2018 END TASK0305607 */


		/*****************************************************************************
         Update trailer due to inserting new coverage rows
         ******************************************************************************/
			Set @varLogMsg = 'Update Trailer'
          	    
			EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                       


			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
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
