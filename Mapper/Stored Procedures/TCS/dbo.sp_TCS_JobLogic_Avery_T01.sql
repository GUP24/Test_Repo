Create Procedure stage.sp_TCS_JobLogic_Avery_T01 (
	@intEmployersID as int,
	@intJobsID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for Avery

Inputs : EmployersID
		JobID
		LoadLogID
		TestMode

Returns : None

Authors : Sean Macklin	17-Nov-2014	QC#197646

History:  Sean Macklin	09-Jan-2015 Update logic for DBL Effective Date when blank.
		  Sean Macklin	24-Feb-2015 Add logic to write DataIOTCSRecord8 records.
		  Sean Macklin	24-Mar-2015 Error out Employees Terminated more than 60 days ago
		  Jay Buckley	June 6, 2016 add newly terminated Employees to dwmapRedcord8 to allow
		  				elimination of AONHewitt records for these termed EEs.
		  				Code also added to fill in Demo term date if there
		  				is a record for the employee on the dwmapRecord8
		  Jay Buckley	May 8, 2020 TASK0438298 create HI TDI coverage record for EEs
						with a WorkState of HI
						May 12, 2020 also updated the code to select the demo record that has
						the earnings amount in Filler29. Without this the file was sporadically
						having earnings of zero on some coverage records.
						
		  Gopala	Nov 25, 2020 TASK0491892
		  				Modified Logic to Update Employment Termination Date only if Input file
		  				last salary change date is less than dw8 last worked date.
		  				This is to account for re-hires who should be included in the file.

Notes:

Sample:

Declare @intEmployersID int
Declare @intJobsID int
Declare @intLogLoadID int
Declare @intTestMode int

Set @intEmployersID = 20002
Set @intJobsID = 1401
Set @intLogLoadID = -1
Set @intTestMode = 1

EXEC dbo.sp_TCS_JobLogic_Avery_T01	@intEmployersID,
									@intJobsID,
									@intLogLoadID,
									@intTestMode
*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)

	Set NoCount On

	Set @varStoredProc = 'sp_TCS_JobLogic_Avery_T01'

	Begin Try

		/*****************************************************************************
		Add terminated employees to dwmapRecord8		added by Jay buckley6/2016
		******************************************************************************/
		
		Set @varLogMsg = 'Add termianted empployeeds to dwmapRecorfd8'

		Insert Into dwmapRecord8 (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			CustomerIdentifier,
			EmployeeIdentifier,
			LastHireDate,
			LastWorkedDate)
		Select
			GetDate (),
			@intJobsID,
			@intLogLoadID ,
			1,
			1,
			@intEmployersID,
			TCS1.CustomerNumber,
			TCS1.EmployeeID,
			TCS1.HireDate,
			TCS1.EmploymentterminationDate
				from DataOutTCSDemo TCS1
		where TCS1.mapJobsID = @intJobsId
			and TCS1.EmploymentTerminationDate is not NULL
			and not exists (Select * from dwmapRecord8 Rec8
						where Rec8.mapJobID = @intJobsId
							and Rec8.mapClientID = @intEmployersID
							and Rec8.CustomerIdentifier = TCS1.CustomerNumber
							and Rec8.EmployeeIdentifier = TCS1.EmployeeID)
		
		Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
				
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Update Termination Date when Null and there is a match on dwmapRecord8
		******************************************************************************/
		
		Set @varLogMsg = 'Update EmployementTerminationDate'
		
		--TASK0491892
		Update Demo
			Set Demo.EmploymentTerminationDate = Rec81.LastWorkedDate
		From DataOutTCSDemo Demo
		Left Outer Join DataInTCSDemo DemoIn
			On Demo.mapJobsID = DemoIn.mapJobsID
			And Demo.EmployeeID = DemoIn.EmployeeID
			And DemoIn.DateOfLastSalaryChange IS NOT NULL
		Left Outer Join dwmapRecord8 Rec81
			On Demo.mapJobsID = Rec81.mapJobID
			And Demo.EmployeeID = Rec81.EmployeeIdentifier
		Where Demo.mapJobsID = @intJobsID
			and Demo.EmploymentTerminationDate is NULL
			and CAST(DemoIn.DateOfLastSalaryChange as Date) < CAST(Rec81.LastWorkedDate as Date)
			         		
		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		
		/*****************************************************************************
		Error out Employees Terminated more than 60 days ago
		******************************************************************************/

		Set @varLogMsg = 'Error out Employees Terminated more than 60 days ago'

		Update D
			Set ErrorFlag = 99
		From DataOutTCSDemo D
		Where mapjobsid = 3704
			And DateAdd (dd,60,EmploymentTerminationDate) < GetDate ()
			And EmploymentTerminationDate Is Not Null

		Set @varLogMsg = @varLogMsg + ' - Demo: ' + CAST (@@RowCount As VarChar)
		
		Update Ded
			Set ErrorFlag = 99
		From DataOutTCSDeduction Ded
		Left Outer Join DataOutTCSDemo  Demo
			On	Demo.mapJobsId = Ded.mapJobsId
			And Demo.EmployeeID = Ded.EmployeeID
		Where Ded.mapjobsid = @intJobsID
			And Demo.ErrorFlag  Is Not Null

		Set @varLogMsg = @varLogMsg + ', Deduction: ' + CAST (@@RowCount As VarChar)
		
		Update Cov
			Set ErrorFlag = 99
		From DataOutTCSCoverage Cov
		Left Outer Join DataOutTCSDemo  Demo
			On	Demo.mapJobsId = Cov.mapJobsId
			And Demo.EmployeeID = Cov.EmployeeID
		Where Cov.mapjobsid = @intJobsID
			And Demo.ErrorFlag  Is Not Null

		Set @varLogMsg = @varLogMsg + ', Coverage: ' + CAST (@@RowCount As VarChar)
		
		Update FMLA1
			Set ErrorFlag = 99
		From DataOutTCSFMLA1 FMLA1
		Left Outer Join DataOutTCSDemo  Demo
			On	Demo.mapJobsId = FMLA1.mapJobsId
			And Demo.EmployeeID = FMLA1.EmployeeID
		Where FMLA1.mapjobsid = @intJobsID
			And Demo.ErrorFlag  Is Not Null

		Set @varLogMsg = @varLogMsg + ', FMLA1: ' + CAST (@@RowCount As VarChar)
		
		Update FMLA2
			Set ErrorFlag = 99
		From DataOutTCSFMLA2 FMLA2
		Left Outer Join DataOutTCSDemo  Demo
			On	Demo.mapJobsId = FMLA2.mapJobsId
			And Demo.EmployeeID = FMLA2.EmployeeID
		Where FMLA2.mapjobsid = @intJobsID
			And Demo.ErrorFlag Is Not Null

		Set @varLogMsg = @varLogMsg + ', FMLA2: ' + CAST (@@RowCount As VarChar)
		
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Update Coverage Earnings
		******************************************************************************/

		Set @varLogMsg = 'Update Coverage Earnings'

		Update Cov
			Set Cov.Earnings =	Case
									When Product = '0031' Then Right ('00000000' + Left (IsNull (Demo.Filler29,''),8),8)
									Else Right ('00000000' + Cast (Left (IsNull (Demo.Filler29,''),8) * 52 / 12 As Varchar(8)),8)
								End
		From DataOutTCSCoverage Cov
		Left Outer Join DataInTCSDemo  Demo
			On	Demo.mapJobsId = Cov.mapJobsId
			And Demo.EmployeeID = Cov.EmployeeID
			And Demo.Filler29 IS NOT NULL		--- Jay added 5/12/2020
		Where Cov.mapjobsid = @intJobsID

		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Update Coverage Post Tax Contribution
		******************************************************************************/

		Set @varLogMsg = 'Update Coverage Post Tax Contribution'

		Update Cov
			Set Cov.EmployeePostTaxContribution = '000000'
		From DataOutTCSCoverage Cov
		Where	Cov.mapjobsid = @intJobsID
			And	Cov.Product = '0031' 
	
		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Update Invalid Employee Phone Numbers
		******************************************************************************/

		Set @varLogMsg = 'Update Invalid Employee Phone Numbers'

		Update FMLA1
			Set EmployeeHomePhone = '9999999999'
		From DataOutTCSFMLA1 FMLA1
		Where	mapjobsid = @intJobsID
			And (   EmployeeHomePhone Is Null
				 or Len (EmployeeHomePhone) < 10)
	
		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Update Blank Reporting Groups
		******************************************************************************/

		Set @varLogMsg = 'Update Blank Reporting Groups'

		Update FMLA2
			Set ReportingGroup = '999999'
		From DataOutTCSFMLA2 FMLA2
		Where	mapjobsid = @intJobsID
			And (   IsNull (FMLA2.ReportingGroup,'') = ''
				 or FMLA2.ReportingGroup = '000000')
	
		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*****************************************************************************
		Update Division
		******************************************************************************/

		Set @varLogMsg = 'Update Division'

		Update Cov
			Set Cov.Division = IsNull (Right (FMLA2.ReportingGroup,4),'0999')
		From DataOutTCSCoverage Cov
		Left Outer Join DataOutTCSFMLA2 FMLA2
			On FMLA2.mapJobsID= Cov.mapJobsID
			And FMLA2.EmployeeID = Cov.EmployeeID
		Where Cov.mapJobsID = @intJobsID

		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		/*****************************************************************************
		Update STD policy number 633121 peg number 
		******************************************************************************/

		Set @varLogMsg = 'Update STD policy number 633121 peg number '

		Update Cov
			Set Cov.PolicyEligibilityGroupClass = '001'
		From DataOutTCSCoverage Cov
		Left Outer Join DataOutTCSFMLA2 FMLA2
			On FMLA2.mapJobsID= Cov.mapJobsID
			And FMLA2.EmployeeID = Cov.EmployeeID
		Where Cov.mapJobsID = @intJobsID
			And Cov.Policy = '00633121'
			And Cov.Product	= '0031'

		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Add DBL Products to Coverage
		******************************************************************************/

		Set @varLogMsg = 'Add DBL Products to Coverage'

		Insert Into DataOutTCSCoverage (
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			PersonsID,
			SubscriberMapperID,
			IsSubscriber,
			PersonsMapperID,
			DependentsMapperID,
			MapperID,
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
		Select
			D.mapEmployersID,
			D.mapJobsID,
			D.mapFileLoadLogID,
			D.PersonsID,
			D.SubscriberMapperID,
			D.IsSubscriber,
			D.PersonsMapperID,
			D.DependentsMapperID,
			D.MapperID,
			'03',
			D.CustomerNumber,
			D.EmployeeID,
			'0008',																-- Product
			'00633125',															-- Policy
			'0001',																-- Division
			'001',																-- PolicyEligibilityGroupClass
			'01',																-- Choice
			/*
			Arsenault, Michelle M <c2mxp>, 12/19/2014: We need to make an update to the Effective date of coverage for DBL product 
													   when the effective date is blank. We need to default it to 1/1/2015 if hire date is prior to 1/1/205 
													   or use hire date if hire date is after 1/1/2015.
			*/
			IsNull (Cov.EffectiveDateofEmployeeCoverage,Case When Convert (Varchar,Cast (D.HireDate As Datetime),112) < 20150101 Then '01/01/2015' Else D.HireDate End),	-- EffectiveDateofEmployeeCoverage
			Null,																-- CoverageTerminationDate
			Right ('00000000' + Left (IsNull (D.Filler29,''),8),8),				-- Earnings
			'WK',																-- EarningsPeriod
			'000000'															-- EmployeePostTaxContribution
		From DataInTCSDemo D
		Left Outer Join DataOutTCScoverage Cov
			On	Cov.mapJobsId = D.mapJobsId
			And Cov.EmployeeID = D.EmployeeId
			And Cov.Product = '0031'
		Where	D.mapjobsid = @intJobsID
			And D.WorkStateProvince = 'NY'
			And D.Filler29 IS NOT NULL		--- Jay added 5/12/2020

		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Add TDI Products to Coverage					Jay 5/8/2020
		******************************************************************************/

		Set @varLogMsg = 'Add TDI Products to Coverage'

		Insert Into DataOutTCSCoverage (
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			PersonsID,
			SubscriberMapperID,
			IsSubscriber,
			PersonsMapperID,
			DependentsMapperID,
			MapperID,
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
		Select
			D.mapEmployersID,
			D.mapJobsID,
			D.mapFileLoadLogID,
			D.PersonsID,
			D.SubscriberMapperID,
			D.IsSubscriber,
			D.PersonsMapperID,
			D.DependentsMapperID,
			D.MapperID,
			'03',
			D.CustomerNumber,
			D.EmployeeID,
			'0045',																-- Product
			'00950057',															-- Policy
			'0001',																-- Division
			'001',																-- PolicyEligibilityGroupClass
			'01',																-- Choice
			Case 
				When Convert (Varchar,Cast (D.HireDate As Datetime),112) < 20190701 
				Then '07/01/2019' Else D.HireDate 
			End,																-- EffectiveDateofEmployeeCoverage
			Null,																-- CoverageTerminationDate
			Right ('00000000' + Left (IsNull (D.Filler29,''),8),8),				-- Earnings
			'WK',																-- EarningsPeriod
			'000000'															-- EmployeePostTaxContribution
		From DataInTCSDemo D
		Where	D.mapjobsid = @intJobsID
			And D.WorkStateProvince = 'HI'
			And D.Filler29 IS NOT NULL		--- Jay added 5/12/2020

		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		/*** End 05/08/2020 new code ***/
		
		/*****************************************************************************
		Add Record8 Data
		******************************************************************************/
		Set @varLogMsg = 'Add Record8 Data'

		Delete From DataIOTCSRecord8
		Where mapJobID = @intJobsId

		Insert Into DataIOTCSRecord8 (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			CustomerNumber,
			EmployeeID,
			Field1,
			Field2)
		Select
			GetDate (),
			@intJobsID,
			@intLogLoadID ,
			1,
			1,
			@intEmployersID,
			TCS.CustomerNumber,
			TCS.EmployeeID,
			TCS.EmployeeTaxpayerID, 
			Right (TCS.Filler29,8)
		from DataOutTCSDemo TCS
		where mapJobsID = @intJobsId

		Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		/*****************************************************************************
		Update Trailer Record Counts
		******************************************************************************/

		Set @varLogMsg = 'Update Trailer Record Counts'
		Exec sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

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

		--This wilAl Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch
End

go
dba.stagetodbo
go