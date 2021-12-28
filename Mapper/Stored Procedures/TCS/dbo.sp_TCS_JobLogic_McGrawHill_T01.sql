Create Procedure stage.sp_TCS_JobLogic_McGrawHill_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for McGrawHill

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley
		  Rachel Farris July 25, 2017 QC#207566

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

	SET @intClientID = 22128
	SET @intJobID = 5243
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_McGrawHill_T01'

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

	 /*****************************************************************************
          Error out Headers and create a new one
        ******************************************************************************/
		
		SET @varLogMsg = 'Error Header'          



		UPDATE H            
		SET mapErrorCode = '99'            
		FROM DataIOTCSHeader H            
		WHERE mapClientID = @intClientID            
		and mapJobID = @intJobID            
  		and mapDirectionFlag = 0

		/* Create a record for the Physical mapRecordType */
			INSERT INTO DataIOTCSHeader
			   (mapDataChangeDate
			   ,mapJobID
			   ,mapJobRunLogID
			   ,mapDirectionFlag
			   ,mapSystemID
			   ,mapClientID
			   ,mapRecordType
			   ,mapActionCode
			   ,mapErrorCode
			   ,RecordType
			   ,ProcessDateTime
			   ,CustomerNumber
			   ,CustomerName
			   ,EnrollmentType)

			select GetDate() ,
				@intJobID ,
				@intJobRunLogID ,
				0,
				@intSystemID ,
				@intClientID ,
				null,
				null ,
				null ,
				'01' ,
				CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000' ,
				(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID) ,
				(Select EmployerName From mapEmployers Where mapEmployersID = @intClientID) ,
				'1'
		
			 


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************          
	  Update Demo file for EmployIDType, MaritalStatus, SickPayHours and WeeklyScheduledWorkHours.
	******************************************************************/          
	SET @varLogMsg = 'Update Demo - Multiple Fields'          
	          
	UPDATE Demo
		Set EmployeeIDType = 'EEID',
		    MaritalStatus =  
			(Case
				When (MaritalStatus = 'SIN') Then 'SGL'
				Else MaritalStatus
			End),
		    SickPayHours = '000000',
		    WeeklyScheduledWorkHours = 
		    Case
		    When WeeklyScheduledWorkHours not like '%.%' Then Right('00000' + WeeklyScheduledWorkHours + '00',5)
		    
		    When Substring(Right('00000' + WeeklyScheduledWorkHours,6),5,1) = '.' Then Replace(Right('00000' + WeeklyScheduledWorkHours + '0',6),'.','')
		    
		    When substring(Right('00000' + WeeklyScheduledWorkHours,7),4,1) = '.' Then Replace(Left(right('00000' + WeeklyScheduledWorkHours,7),6),'.','')
		    
		    Else Replace(RIGHT('00000' + WeeklyScheduledWorkHours,6),'.','')
		    
		    END
		    
		
	FROM DataIOTCSDemo Demo
		WHERE Demo.mapJobID = @intJobID
		  AND Demo.mapDirectionFlag = 0
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	
          /******************************************************************                                                                        
            Update Coverage record to error out Choice 01 when there is an 02
          *******************************************************************/    
          SET @varLogMsg = 'Update Coverage - Error Choice 01 When matching 02'
          UPDATE Cover1  
          Set mapErrorCode = 99  
                   FROM DataIOTCSCoverage Cover1
          WHERE Cover1.mapClientID = @intClientID
                   AND Cover1.mapJobID = @intJobID  
                   AND Cover1.mapDirectionFlag = 0
                   AND Cover1.Choice = '01' 
                   AND Exists (Select Cover2.EmployeeID from DataIOTCSCoverage Cover2
                             WHERE Cover2.mapClientID = @intClientID
                                      AND Cover2.mapJobID = @intJobID  
                                      AND Cover2.mapDirectionFlag = 0
                                      AND Cover2.EmployeeID = Cover1.EmployeeID
                                      AND Cover2.Product = Cover1.Product
                                      AND Cover2.Policy = Cover1.Policy
                                      AND Cover2.Division = Cover1.Division
                                      AND Cover2.PolicyEligibilityGroupClass = Cover1.PolicyEligibilityGroupClass
                                      AND Cover2.Choice = '02')
          
          Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
          Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	
	/******************************************************************
	Update Coverage Record PEG values
	*******************************************************************/
	SET @varLogMsg = 'Update Coverage Peg Values'      
	  
		          
		UPDATE Cov
			Set Cov.Policy = carSkPrdPeg.Field2,
			    Cov.PolicyEligibilityGroupClass = carSKPrdPeg.Field5,
			    Cov.EmployeePostTaxContribution = carSKPrdPeg.Field7
		FROM DataIOTCSCoverage Cov
			
		Inner Join DataIOTCSDemo Demo
			on Demo.mapJobID = Cov.mapJobID
			and Demo.mapDirectionFlag = 1
			and Demo.employeeid = cov.EmployeeID
		Inner Join mapJobDataConfig carSKPrdPeg
			on carSKPrdPeg.mapJobID = Cov.mapJobID
			and carSKPrdPeg.mapJobDataConfigDetailID = 148
		        and carSKPrdPeg.ActiveConfiguration = 1
		        and carSKPrdPeg.Field1 = Cov.Product
			and	CAST(DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 as Decimal(10,4)) >= carSKPRDPeg.Field3
			and	CAST(DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 as Decimal(10,4)) < carSKPRDPeg.Field4
	
             WHERE Cov.mapJobID = @intJobID
			  AND Cov.mapDirectionFlag = 0
  			  and carSKPrdPeg.Field6 = cov.Choice
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update FMLA2 Records Hours Worked in Past 12 Months formatting
	*******************************************************************/
		SET @varLogMsg = 'Update FMLA2 - HoursWorkedPast12'          
			          
		UPDATE FMLA2
		     Set FMLA2.HoursWorkedInPast12Months = 
		 	Case
		            When FMLA2.HoursWorkedInPast12Months not like '%.%' Then Right('000000' + FMLA2.HoursWorkedInPast12Months + '00',6)
		            When Substring(Right('000000' + FMLA2.HoursWorkedInPast12Months,7),6,1) = '.' Then Replace(Right('000000' + FMLA2.HoursWorkedInPast12Months + '0',7),'.','')
		            Else Replace(RIGHT('000000' + FMLA2.HoursWorkedInPast12Months,7),'.','')
		        END
		From DataIOTCSFMLA2 FMLA2
		Where FMLA2.mapJobID = @intJobID
		  and FMLA2.mapDirectionFlag = 0
		  
	
			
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
