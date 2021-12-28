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
		  Gopala 4/26/2018 TASK0239188 (Update Deduction Amounts)
		  Gopala 7/5/2018  TASK0260935 (Update Earnings for Product 15)
		  Gopala 10/4/2018 TASK0286224 (Update Earnings for Products 0469, 0008, 0043, or 0045)
		  Gopala 12/3/2020 TASK0492474 (Remove data from Demo Filler29 - outbound only mapDirectionFlag = 0)
		  Gopala 12/21/2020 TASK0492474 (Remove data from Deduction Filler28 - outbound only mapDirectionFlag = 0)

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
	Update Coverage Record Earnings for Product 0469, 0008, 0043, or 0045 not 0015   --TASK0286224
	*******************************************************************/
	SET @varLogMsg = 'Update Earnings for Product 15'      
	  
		          
		UPDATE Cov
--			Set Cov.Earnings = REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,FMLA2.Filler26,2),'.','')*12/52,8),' ','0'),'-','0')
			Set Cov.Earnings = 
				CASE WHEN Cov.Product in ('0043','0008','0045') THEN '00000100'
				     WHEN Cov.Product = '0469' THEN
				REPLACE(REPLACE(STR(REPLACE(CONVERT(MONEY,FMLA2.Filler26,2),'.','')*12/52,8),' ','0'),'-','0')
				END
		FROM DataIOTCSCoverage Cov
			
		Inner Join DataIOTCSFMLA2 FMLA2
			on FMLA2.mapJobID = Cov.mapJobID
			and FMLA2.mapDirectionFlag = 1
			and FMLA2.employeeid = cov.EmployeeID
             WHERE Cov.mapJobID = @intJobID
			  AND Cov.mapDirectionFlag = 0
			  AND Cov.Product in ('0043','0008','0469','0045')     --= '0015'
 		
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
		
	/******************************************************************
	Update Deduction Amounts per TASK0239188
	*******************************************************************/

		update d
		set DeductionType1 = DeductionType2, 
		    DeductionAmount1 = DeductionAmount2,
			DeductionPeriod1 = DeductionPeriod2,
			DeductionType2 = NULL, 
		    DeductionAmount2 = NULL,
			DeductionPeriod2 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType2 is not null

		update d
		set DeductionType1 = DeductionType3, 
		    DeductionAmount1 = DeductionAmount3,
			DeductionPeriod1 = DeductionPeriod3,
			DeductionType3 = NULL, 
		    DeductionAmount3 = NULL,
			DeductionPeriod3 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType3 is not null


		update d
		set DeductionType1 = DeductionType4, 
		    DeductionAmount1 = DeductionAmount4,
			DeductionPeriod1 = DeductionPeriod4,
			DeductionType4 = NULL, 
		    DeductionAmount4 = NULL,
			DeductionPeriod4 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType4 is not null


		update d
		set DeductionType1 = DeductionType5, 
		    DeductionAmount1 = DeductionAmount5,
			DeductionPeriod1 = DeductionPeriod5,
			DeductionType5 = NULL, 
		    DeductionAmount5 = NULL,
			DeductionPeriod5 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType5 is not null

		update d
		set DeductionType1 = DeductionType6, 
		    DeductionAmount1 = DeductionAmount6,
			DeductionPeriod1 = DeductionPeriod6,
			DeductionType6 = NULL, 
		    DeductionAmount6 = NULL,
			DeductionPeriod6 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType6 is not null


		update d
		set DeductionType1 = DeductionType7, 
		    DeductionAmount1 = DeductionAmount7,
			DeductionPeriod1 = DeductionPeriod7,
			DeductionType7 = NULL, 
		    DeductionAmount7 = NULL,
			DeductionPeriod7 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType7 is not null


		update d
		set DeductionType1 = DeductionType8, 
		    DeductionAmount1 = DeductionAmount8,
			DeductionPeriod1 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType1 is null
		and DeductionType8 is not null
--
		update d
		set DeductionType2 = DeductionType3, 
		    DeductionAmount2 = DeductionAmount3,
			DeductionPeriod2 = DeductionPeriod3,
			DeductionType3 = NULL, 
		    DeductionAmount3 = NULL,
			DeductionPeriod3 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType2 is null
		and DeductionType3 is not null


		update d
		set DeductionType2 = DeductionType4, 
		    DeductionAmount2 = DeductionAmount4,
			DeductionPeriod2 = DeductionPeriod4,
			DeductionType4 = NULL, 
		    DeductionAmount4 = NULL,
			DeductionPeriod4 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType2 is null
		and DeductionType4 is not null


		update d
		set DeductionType2 = DeductionType5, 
		    DeductionAmount2 = DeductionAmount5,
			DeductionPeriod2 = DeductionPeriod5,
			DeductionType5 = NULL, 
		    DeductionAmount5 = NULL,
			DeductionPeriod5 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType2 is null
		and DeductionType5 is not null

		update d
		set DeductionType2 = DeductionType6, 
		    DeductionAmount2 = DeductionAmount6,
			DeductionPeriod2 = DeductionPeriod6,
			DeductionType6 = NULL, 
		    DeductionAmount6 = NULL,
			DeductionPeriod6 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType2 is null
		and DeductionType6 is not null


		update d
		set DeductionType2 = DeductionType7, 
		    DeductionAmount2 = DeductionAmount7,
			DeductionPeriod2 = DeductionPeriod7,
			DeductionType7 = NULL, 
		    DeductionAmount7 = NULL,
			DeductionPeriod7 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType2 is null
		and DeductionType7 is not null


		update d
		set DeductionType2 = DeductionType8, 
		    DeductionAmount2 = DeductionAmount8,
			DeductionPeriod2 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType2 is null
		and DeductionType8 is not null

--
		update d
		set DeductionType3 = DeductionType4, 
		    DeductionAmount3 = DeductionAmount4,
			DeductionPeriod3 = DeductionPeriod4,
			DeductionType4 = NULL, 
		    DeductionAmount4 = NULL,
			DeductionPeriod4 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType3 is null
		and DeductionType4 is not null


		update d
		set DeductionType3 = DeductionType5, 
		    DeductionAmount3 = DeductionAmount5,
			DeductionPeriod3 = DeductionPeriod5,
			DeductionType5 = NULL, 
		    DeductionAmount5 = NULL,
			DeductionPeriod5 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType3 is null
		and DeductionType5 is not null

		update d
		set DeductionType3 = DeductionType6, 
		    DeductionAmount3 = DeductionAmount6,
			DeductionPeriod3 = DeductionPeriod6,
			DeductionType6 = NULL, 
		    DeductionAmount6 = NULL,
			DeductionPeriod6 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType3 is null
		and DeductionType6 is not null


		update d
		set DeductionType3 = DeductionType7, 
		    DeductionAmount3 = DeductionAmount7,
			DeductionPeriod3 = DeductionPeriod7,
			DeductionType7 = NULL, 
		    DeductionAmount7 = NULL,
			DeductionPeriod7 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType3 is null
		and DeductionType7 is not null


		update d
		set DeductionType3 = DeductionType8, 
		    DeductionAmount3 = DeductionAmount8,
			DeductionPeriod3 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType3 is null
		and DeductionType8 is not null

--
		update d
		set DeductionType4 = DeductionType5, 
		    DeductionAmount4 = DeductionAmount5,
			DeductionPeriod4 = DeductionPeriod5,
			DeductionType5 = NULL, 
		    DeductionAmount5 = NULL,
			DeductionPeriod5 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType4 is null
		and DeductionType5 is not null

		update d
		set DeductionType4 = DeductionType6, 
		    DeductionAmount4 = DeductionAmount6,
			DeductionPeriod4 = DeductionPeriod6,
			DeductionType6 = NULL, 
		    DeductionAmount6 = NULL,
			DeductionPeriod6 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType4 is null
		and DeductionType6 is not null


		update d
		set DeductionType4 = DeductionType7, 
		    DeductionAmount4 = DeductionAmount7,
			DeductionPeriod4 = DeductionPeriod7,
			DeductionType7 = NULL, 
		    DeductionAmount7 = NULL,
			DeductionPeriod7 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType4 is null
		and DeductionType7 is not null


		update d
		set DeductionType4 = DeductionType8, 
		    DeductionAmount4 = DeductionAmount8,
			DeductionPeriod4 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType4 is null
		and DeductionType8 is not null
--
		update d
		set DeductionType5 = DeductionType6, 
		    DeductionAmount5 = DeductionAmount6,
			DeductionPeriod5 = DeductionPeriod6,
			DeductionType6 = NULL, 
		    DeductionAmount6 = NULL,
			DeductionPeriod6 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType5 is null
		and DeductionType6 is not null


		update d
		set DeductionType5 = DeductionType7, 
		    DeductionAmount5 = DeductionAmount7,
			DeductionPeriod5 = DeductionPeriod7,
			DeductionType7 = NULL, 
		    DeductionAmount7 = NULL,
			DeductionPeriod7 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType5 is null
		and DeductionType7 is not null


		update d
		set DeductionType5 = DeductionType8, 
		    DeductionAmount5 = DeductionAmount8,
			DeductionPeriod5 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType5 is null
		and DeductionType8 is not null
--
		update d
		set DeductionType6 = DeductionType7, 
		    DeductionAmount6 = DeductionAmount7,
			DeductionPeriod6 = DeductionPeriod7,
			DeductionType7 = NULL, 
		    DeductionAmount7 = NULL,
			DeductionPeriod7 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType6 is null
		and DeductionType7 is not null


		update d
		set DeductionType6 = DeductionType8, 
		    DeductionAmount6 = DeductionAmount8,
			DeductionPeriod6 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType6 is null
		and DeductionType8 is not null

--
		update d
		set DeductionType7 = DeductionType8, 
		    DeductionAmount7 = DeductionAmount8,
			DeductionPeriod7 = DeductionPeriod8,
			DeductionType8 = NULL, 
		    DeductionAmount8 = NULL,
			DeductionPeriod8 = NULL
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and DeductionType7 is null
		and DeductionType8 is not null

--
		update d
		SET DeductionAmount1 = 
			CASE 
				WHEN d.DeductionAmount1 IS NULL THEN '000000000' ELSE DeductionAmount1
			END,
		 DeductionAmount2 = 
			CASE 
				WHEN d.DeductionAmount2 IS NULL THEN '000000000' ELSE DeductionAmount2
			END,
		 DeductionAmount3 = 
			CASE 
				WHEN d.DeductionAmount3 IS NULL THEN '000000000' ELSE DeductionAmount3
			END,
		 DeductionAmount4 = 
			CASE 
				WHEN d.DeductionAmount4 IS NULL THEN '000000000' ELSE DeductionAmount4
			END,
		 DeductionAmount5 = 
			CASE 
				WHEN d.DeductionAmount5 IS NULL THEN '000000000' ELSE DeductionAmount5
			END,
		 DeductionAmount6 = 
			CASE 
				WHEN d.DeductionAmount6 IS NULL THEN '000000000' ELSE DeductionAmount6
			END,
		 DeductionAmount7 = 
			CASE 
				WHEN d.DeductionAmount7 IS NULL THEN '000000000' ELSE DeductionAmount7
			END,
		 DeductionAmount8 = 
			CASE 
				WHEN d.DeductionAmount8 IS NULL THEN '000000000' ELSE DeductionAmount8
			END
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		
		update d
		set DeductionAmount1 = 
			CASE 
				WHEN d.DeductionPeriod1 = 'SM' THEN REPLACE(STR((DeductionAmount1 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod1 = 'BW' THEN REPLACE(STR((DeductionAmount1 * 26)/52, 9), ' ', '0')
			END,
		 DeductionAmount2 = 
			CASE 
				WHEN d.DeductionPeriod2 = 'SM' THEN REPLACE(STR((DeductionAmount2 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod2 = 'BW' THEN REPLACE(STR((DeductionAmount2 * 26)/52, 9), ' ', '0')
			END,
		 DeductionAmount3= 
			CASE 
				WHEN d.DeductionPeriod3 = 'SM' THEN REPLACE(STR((DeductionAmount3 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod3 = 'BW' THEN REPLACE(STR((DeductionAmount3 * 26)/52, 9), ' ', '0')
			END,
		 DeductionAmount4 = 
			CASE 
				WHEN d.DeductionPeriod4 = 'SM' THEN REPLACE(STR((DeductionAmount4 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod4 = 'BW' THEN REPLACE(STR((DeductionAmount4 * 26)/52, 9), ' ', '0')
			END,
		 DeductionAmount5 = 
			CASE 
				WHEN d.DeductionPeriod5 = 'SM' THEN REPLACE(STR((DeductionAmount5 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod5 = 'BW' THEN REPLACE(STR((DeductionAmount5 * 26)/52, 9), ' ', '0')
			END,
		 DeductionAmount6 = 
			CASE 
				WHEN d.DeductionPeriod6 = 'SM' THEN REPLACE(STR((DeductionAmount6 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod6 = 'BW' THEN REPLACE(STR((DeductionAmount6 * 26)/52, 9), ' ', '0')
			END,
		 DeductionAmount7 = 
			CASE 
				WHEN d.DeductionPeriod7 = 'SM' THEN REPLACE(STR((DeductionAmount7 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod7 = 'BW' THEN REPLACE(STR((DeductionAmount7 * 26)/52, 9), ' ', '0')
			END,
		DeductionAmount8 = 
			CASE 
				WHEN d.DeductionPeriod8 = 'SM' THEN REPLACE(STR((DeductionAmount8 * 24)/52, 9), ' ', '0')
				WHEN d.DeductionPeriod8 = 'BW' THEN REPLACE(STR((DeductionAmount8 * 26)/52, 9), ' ', '0')
			END
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0


		update d
		set 	d.DeductionPeriod1 = CASE WHEN d.DeductionPeriod1 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod2 = CASE WHEN d.DeductionPeriod2 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod3 = CASE WHEN d.DeductionPeriod3 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod4 = CASE WHEN d.DeductionPeriod4 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod5 = CASE WHEN d.DeductionPeriod5 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod6 = CASE WHEN d.DeductionPeriod6 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod7 = CASE WHEN d.DeductionPeriod7 IS NOT NULL THEN 'WK' END,
			d.DeductionPeriod8 = CASE WHEN d.DeductionPeriod8 IS NOT NULL THEN 'WK' END
		from DataIOTCSDeduction d
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		
         /*****************************************************************************
          Error out Deduction records if they don't have Type or Amount 
         ******************************************************************************/
          Set @varLogMsg = 'Error out Deduction Records'

		Update Ded
		SET Ded.mapErrorCode = 99
		from DataIOTCSDeduction Ded
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and (DeductionType1 is NULL )
		and (DeductionType2 is NULL )
		and (DeductionType3 is NULL )
		and (DeductionType4 is NULL )
		and (DeductionType5 is NULL )
		and (DeductionType6 is NULL )
		and (DeductionType7 is NULL )
		and (DeductionType8 is NULL )

		Update Ded 
		SET Ded.mapErrorCode = 99
		from DataIOTCSDeduction Ded
		where mapjobid = @intJobID
		and mapdirectionflag = 0
		and (DeductionAmount1 is NULL OR DeductionAmount1 = '000000000')
		and (DeductionAmount2 is NULL OR DeductionAmount2 = '000000000')
		and (DeductionAmount3 is NULL OR DeductionAmount3 = '000000000')
		and (DeductionAmount4 is NULL OR DeductionAmount4 = '000000000')
		and (DeductionAmount5 is NULL OR DeductionAmount5 = '000000000')
		and (DeductionAmount6 is NULL OR DeductionAmount6 = '000000000')
		and (DeductionAmount7 is NULL OR DeductionAmount7 = '000000000')
		and (DeductionAmount8 is NULL OR DeductionAmount8 = '000000000')


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/******************************************************************
	Update Demo Records - Clear out Filler29 - TASK0492474
	*******************************************************************/
		SET @varLogMsg = 'Clear out Filler29'          
			          
		UPDATE d
		set Filler29 = NULL
		from DataIOTCSDemo d
		where mapjobid = @intJobID
		AND mapClientID = @intClientID
		and mapdirectionflag = 0
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update Demo Records - Clear out Filler26 - TASK0492474
	*******************************************************************/
		SET @varLogMsg = 'Clear out Filler26'          
			          
		UPDATE d
		set Filler26 = NULL
		from DataIOTCSFMLA2 d
		where mapjobid = @intJobID
		AND mapClientID = @intClientID
		and mapdirectionflag = 0
			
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
	
	--Get the SP name
	Select @varSPName = object_name(@@procid)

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
