Create Procedure stage.sp_TCS_JobLogic_DeltaDental_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for DeltaDental

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Rachel Farris December 12, 2017 TASK0206833

	History : 
			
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

	SET @intClientID = 22155
	SET @intJobID = 5520
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_DeltaDental_T01'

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
	  Update Demo file 
	******************************************************************/          
	SET @varLogMsg = 'Update Demo - Multiple Fields'          
	 
			          
			UPDATE Demo
				Set Demo.WorkStateProvince = Gen.Field32,
				    Demo.Occupation = Gen.Field28
			FROM DataIOTCSDemo Demo
				
			Inner Join DataIOGeneric Gen
				on Demo.mapJobID = Gen.mapjobid 
				and Gen.mapDirectionFlag = 1
				and Demo.employeeid = Gen.field2
			
	             WHERE Demo.mapJobID = 5520
				  AND Demo.mapDirectionFlag = 0
				
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
	/******************************************************************
		Delete Coverage Rows that have no data
	******************************************************************/          
		SET @varLogMsg = 'Delete from Coverage Records'          
		 
		  -- 	Delete Cov From Dataiotcscoverage Cov
			--		WHERE 
			--		       Cov.mapjobid = 5520
			--		   and Cov.mapdirectionflag = 0
			--		   and Cov.product is null
			--		   and Cov.policy is null
		     --  		           and Cov.division is null


 

			Update  cov2
			set cov2.maperrorcode = '99'
				 from dataiotcscoverage cov2
			where cov2.mapjobid = @intJobID 
			  and cov2.mapdirectionflag = 0
			  and cov2.product is null 
		

									
				
			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

			/******************************************************************
	update choice on coverage Rows
	******************************************************************/          
		SET @varLogMsg = 'update choice on Coverage Records'          
		 



 

			Update  cov3
			set cov3.Choice = 
			Case 
			When cov3.choice is null then '01'
			else cov3.choice
			end
				 from dataiotcscoverage cov3
			where cov3.mapjobid = @intJobID 
			  and cov3.mapdirectionflag = 0
			
		

									
				
			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
/******************************************************************
	Create FMLA1 record for all rows in DataIOGeneric
	*******************************************************************/
	
	Set @varLogMsg = 'Create FMLA1 - for EEs in DataIOGeneric'

	Insert Into DataIOTCSFMLA1 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeHomePhone,
		EmployeeWorkPhone,
		EmployeeWorkPhoneExtension,
		EmployeeHomeEmail,
		EmployeeWorkEmail,
		EmployeeWorkMailStreetAddress1,
		EmployeeWorkMailStreetAddress2)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'05',
		Generic1.Field1,					-- CustomerNumber
		Generic1.Field2, 	                                -- EEID 	
		Generic1.Field3,						-- EmployeeHomePhone
		NULL, 							-- EmployeeWorkPhone
		NULL, 							-- EmployeeWorkPhoneExtension
		NULL,  							-- EmployeeHomeEmail
		Generic1.Field34,							-- EmployeeWorkEmail
		NULL, 							-- EmployeeWorkMailStreetAddress1
		NULL							-- EmployeeWorkMailStreetAddress2
	From DataIOGeneric Generic1
	WHERE Generic1.mapJobID = @intJobID
	  AND Generic1.mapDirectionFlag = 1

		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	

/*****************************************************************************
		Update Invalid Employee Phone Numbers
		******************************************************************************/

		Set @varLogMsg = 'Update Invalid Employee Phone Numbers'

		Update FMLA1
			Set EmployeeHomePhone = '9999999999'
		From DataOutTCSFMLA1 FMLA1
		Where	mapjobsid = @intJobID
			And (   EmployeeHomePhone Is Null
				 or Len (EmployeeHomePhone) < 10)
	
		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	/******************************************************************
	Create FMLA2 record for all rows in DataIOGeneric
	*******************************************************************/
		
	Set @varLogMsg = 'Create FMLA2 - for EEs in DataIOGeneric'
	
	Insert Into DataIOTCSFMLA2 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeWorkMailStreetAddress3,
		EmployeeWorkCity,
		EmployeeWorkPostalCode,
		ManagerFirstName,
		ManagerMiddleName,
		ManagerLastName,
		ManagerEmail,
		ManagerPhone,
		HoursWorkedInPast12Months,
		SalaryorHourlyWageIndicator,
		WorkOnSunday,
		WorkOnMonday,
		WorkOnTuesday,
		WorkOnWednesday,
		WorkOnThursday,
		WorkOnFriday,
		WorkOnSaturday,
		DoDaysOffChangeDuringLeave,
		EmployeeJobTitle,
		OfficeName,
		ReportingGroup,
		KeyEmployee)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'06',
		Generic2.Field1,				-- CustomerNumber
		Generic2.Field2,				-- EmployeeID
		NULL,						-- EmployeeWorkMailStreetAddress3
		NULL, 						-- EmployeeWorkCity
		NULL,	   					-- EmployeeWorkPostalCode
		NULL,						-- ManagerFirstName
		NULL,     					-- ManagerMiddleName
		NULL,						-- ManagerLastName
		Generic2.Field33,						-- ManagerEmail
		NULL,						-- ManagerPhone
	    Right('000000' + Generic2.Field18 + '00',6),
		Generic2.Field19,				-- SalaryorHourlyWageIndicator
		Generic2.Field20,						-- WorkOnSunday
		Generic2.Field21,				-- WorkOnMonday
		Generic2.Field22,				-- WorkOnTuesday
		Generic2.Field23,				-- WorkOnWednesday
		Generic2.Field24,				-- WorkOnThursday
		Generic2.Field25,				-- WorkOnFriday
		Generic2.Field26,				-- WorkOnSaturday
		Generic2.Field27,				-- DoDaysOffChangeDuringLeave
		Generic2.Field28,				-- EmployeeJobTitle
		Generic2.Field29,				-- OfficeName
		Generic2.Field30,				--ReportingGroup
		NULL						-- KeyEmployee
	From DataIOGeneric Generic2
	WHERE Generic2.mapJobID = @intJobID
		AND Generic2.mapDirectionFlag = 1
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
/*****************************************************************************
          Error out Trailers and create a new one
         ******************************************************************************/
          Set @varLogMsg = 'Error out Trailers and Create new'
          
          
          Update TRL    
                   Set TRL.mapErrorCode = 99
          From DataIOTCSTrailer TRL
          Where TRL.mapJobID = @intjobID
                   and TRL.mapDirectionFlag = 0
                   
          Insert Into DataIOTCSTrailer (
                   mapDataChangeDate,
                   mapJobID,
                   mapJobRunLogID,
                   mapDirectionFlag,
                   mapSystemID,
                   mapClientID,
                   RecordType,
                   CustomerNumber               )
          Values (
                   GetDate (),
                   @intJobID,
                   @intJobRunLogID,
                   0,
                   @intSystemID,
                   @intClientID,
                   '99',
         	 (Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
          	)
                             
         EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                       


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	End Try
	
	Begin Catch
	
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
