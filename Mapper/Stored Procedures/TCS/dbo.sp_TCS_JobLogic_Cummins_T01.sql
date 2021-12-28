Create Procedure stage.sp_TCS_JobLogic_Cummins_T01 (
	@intEmployersID as int,
	@intJobsID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for Cummins

Inputs : EmployersID
JobID
LoadLogID
TestMode

Returns : None

Authors : G Finn QC103421 09/17/2010

History:
G Finn 02/04/2011: Fixed Bug to include leading Zeros in Employee Id Field

Notes:

Sample:

Declare @intEmployersID int
Declare @intJobsID int
Declare @intLogLoadID int
Declare @intTestMode int

SET @intEmployersID = 20020
SET @intJobsID = 1435
SET @intLogLoadID = -1
SET @intTestMode = 1

Exec dbo.sp_TCS_JobLogic_Cummins_T01 @intEmployersID,
@intJobsID,
@intLogLoadID,
@intTestMode
*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)
	Declare @varCustomerNumber varchar(255)

	Set NoCount On

	Begin Try  
		Set @varStoredProc = 'sp_TCS_JobLogic_Cummins_T01'

		Exec sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT

		/*****************************************************************************
		TCS Mapping - DBL Coverage Record Mapping
		******************************************************************************/
		Set @varLogMsg = 'TCS Mapping - DBL Coverage Record Mapping'

		Insert Into DataOutTCSCoverage (
			mapEmployersID,
			mapJobsID,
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
			@intEmployersID,																-- mapEmployersID
			@intJobsID,																		-- mapJobsID
			'03',																			-- RecordType
			ISNULL(@varCustomerNumber,'330949253'),											-- CustomerNumber
			PER.EmployeeID,																--	EmployeeId
			'0008',																			-- Product
			'00122720',																		-- Policy
			IsNull (JDC.Field4,'0999'),														-- Division
			'001',																			-- PolicyEligibilityGroupClass
			'01',																			-- Choice
			-- IsNull (PER.STDStartDate,PER.LatestHireDate),								-- EffectiveDateofEmployeeCoverage
			Convert (Varchar,dbo.mapMaxdate(PER.STDStartDate,PER.LatestHireDate),101),		-- EffectiveDateofEmployeeCoverage
			PER.STDEndDate,																	-- CoverageTerminationDate
			'00000000',																		-- Earnings
			'WK',																			-- EarningsPeriod
			'000000'																		-- EmployeePostTaxContribution
		From dbo.fxn_834PersonalInformation(@intJobsID) As PER
		Left Outer Join mapJobDataConfig JDC
			On PER.BranchCode = JDC.Field1
			And PER.mapJobsID = JDC.mapJobID
		Where	PER.mapJobsID = @intJobsID
			And PER.WorkState='NY'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		TCS Mapping - TDB Coverage Record Mapping
		******************************************************************************/
		Set @varLogMsg = 'TCS Mapping - TDB Coverage Record Mapping'

		Insert Into DataOutTCSCoverage (
			mapEmployersID,
			mapJobsID,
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
			@intEmployersID, -- mapEmployersID
			@intJobsID, -- mapJobsID
			'03', -- RecordType
			ISNULL(@varCustomerNumber,'330949253'), -- CustomerNumber
			PER.EmployeeID,
			'0043', -- Product
			'00605629', -- Policy
			IsNull (JDC.Field4,'0999'), -- Division
			'001', -- PolicyEligibilityGroupClass
			'01', -- Choice
			-- IsNull (PER.STDStartDate,PER.LatestHireDate), -- EffectiveDateofEmployeeCoverage
			Convert (Varchar,dbo.mapMaxdate(PER.STDStartDate,PER.LatestHireDate),101),
			PER.STDEndDate, -- CoverageTerminationDate
			'00000000', -- Earnings
			'WK', -- EarningsPeriod
			'000000' -- EmployeePostTaxContribution
		From dbo.fxn_834PersonalInformation(@intJobsID) AS PER
		left outer join mapJobDataConfig JDC
			on PER.BranchCode = JDC.Field1
			and PER.mapJobsID = JDC.mapJobID
		Where	PER.mapJobsID = @intJobsID
			And PER.WorkState = 'NJ'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		TCS Mapping - Deduction Record Mapping
		******************************************************************************/
		Set @varLogMsg = 'TCS Mapping - Deduction Record Mapping'

		Declare @tblDeductionTypes Table (
			Priority Int,
			DeductionName VarChar (30),
			DeductionCode VarChar (10))

		Insert Into @tblDeductionTypes Values (1,'Medical/Rx','PREMED')
		Insert Into @tblDeductionTypes Values (2,'Dental','PREDEN')
		Insert Into @tblDeductionTypes Values (3,'Basic Life Contributory','GSELIF')
		Insert Into @tblDeductionTypes Values (4,'Spouse Life Contributory','GSSLIF')
		Insert Into @tblDeductionTypes Values (5,'Dependent Life Contributory','GSDLIF')


		Select 
			EmployeeId = INS.EmployeeId,
			Code = HI.HI_C022_02_Industry_Code,
			ShortCode = DedTypes.DeductionCode,
			Amount = HI.HI_C022_05_Monetary_Amount,
			Period = Case HI.HI_C022_04_Date_Time
						When 'Monthly' Then 'MO' 
						When 'Weekly' Then 'WK'
						Else ''
					End,
			Row_Number() Over(Partition By HI.EmployeeId Order By DedTypes.Priority) As 'DeductionOrder'
		Into #TempResults
		From DATAIN834HI HI
		Inner Join dbo.DataIn834INS INS
			On INS.RecordID = HI.ParentRecordID
			And	INS.mapJobsId = HI.mapJobsId
		Inner Join @tblDeductionTypes DedTypes
			On HI.HI_C022_02_Industry_Code = DedTypes.DeductionName
		Left Outer Join (
						Select
							EmployeeId,
							count(*) As DeductionCount
						From DATAIN834HI
						Where	mapJobsId = @intJobsID
							And	HI_C022_05_Monetary_Amount > 0
						Group By EmployeeId) EmployeeCount
			On	HI.EmployeeId = EmployeeCount.EmployeeId
		Where	HI.mapJobsId = @intJobsID
			And HI.HI_C022_05_Monetary_Amount > 0
			And Exists (Select * From DataOutTCSCoverage Cov Where Cov.mapJobsId = HI.mapJobsId And Cov.EmployeeId = INS.EmployeeId)

		Insert Into DataOutTCSDeduction (
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			RecordType,
			CustomerNumber,
			EmployeeID,
			DeductionType1,
			DeductionAmount1,
			DeductionPeriod1,
			DeductionType2,
			DeductionAmount2,
			DeductionPeriod2,
			DeductionType3,
			DeductionAmount3,
			DeductionPeriod3,
			DeductionType4,
			DeductionAmount4,
			DeductionPeriod4,
			DeductionType5,
			DeductionAmount5,
			DeductionPeriod5,
			DeductionAmount6,
			DeductionAmount7,
			DeductionAmount8)
		Select Distinct
			@intEmployersID, -- mapEmployersID
			@intJobsID,
			-1,
			'04',
			IsNull (@varCustomerNumber,'330949253'), --CustomerNumber
			EmployeeId,
			Type1 = Max(Case When DeductionOrder = 1 Then ShortCode End),
			Amount1 = Max(Case When DeductionOrder = 1 Then Right ('000000000'+ Cast (Amount AS varchar), 9) else '000000000' End),
			Period1 = Max(Case When DeductionOrder = 1 Then Period End),
			Type2= Max(Case When DeductionOrder = 2 Then ShortCode End),
			Amount2 = Max(Case When DeductionOrder = 2 Then Right ('000000000'+ Cast (Amount AS varchar), 9) else '000000000' End),
			Period2 = Max(Case When DeductionOrder = 2 Then Period End),
			Type3 = Max(Case When DeductionOrder = 3 Then ShortCode End),
			Amount3 = Max(Case When DeductionOrder = 3 Then Right ('000000000'+ Cast (Amount AS varchar), 9) else '000000000' End),
			Period3 = Max(Case When DeductionOrder = 3 Then Period End),
			Type4 = Max(Case When DeductionOrder = 4 Then ShortCode End),
			Amount4 = Max(Case When DeductionOrder = 4 Then Right ('000000000'+ Cast (Amount AS varchar), 9) else '000000000' End),
			Period4 = Max(Case When DeductionOrder = 4 Then Period End),
			Type5 = Max(Case When DeductionOrder = 5 Then ShortCode End),
			Amount5 = Max(Case When DeductionOrder = 5 Then Right ('000000000'+ Cast (Amount AS varchar), 9) else '000000000' End),
			Period5 = Max(Case When DeductionOrder = 5 Then Period End),
			'000000000',
			'000000000',
			'000000000'
		From #TempResults
		Group By EmployeeId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Update Trailer Record Counts
		******************************************************************************/
		Set @varLogMsg = 'Update Trailer Record Counts'

		Exec sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID

		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	End Try  

	Begin Catch  

		Select @varSPName = OBJECT_NAME(@@PROCID)
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)  
		Set @varMessage = @varSPName + ' :: ' + IsNull (@varMessage,'')  
		RaisError(@varMessage, 16, 1)  

	End Catch;  

End
Go

Exec DBA.StageToDbo
Go
