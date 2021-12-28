create procedure stage.sp_DATAOUT_PLIC_C01_834_UHC
						(
						@intEmployersID 	as int, 
						@intJobsID 		as int,
						@intFileLoadLogID	as int,
						@intTestMode		as int,
						@intAuditMode		as int
						)


AS


/******************************************************************
Purpose :	This Proc will do a Sapient P02 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/20/2002

History:	Hung Bui		08/20/2002	Created

		Nathan Johnson		04/30/2004	Modified
		Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

		Nathan Johnson		05/06/2004	Modified
		Fixed a JOIN issue on the custom code below... 
		...was "ON DO.PersonsMapperID = DO.PersonsMapperID"

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_Interface_Sapient_P02_SemiMonthly_Payroll @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C			numeric

DECLARE	@varIsaID			varchar(15)
DECLARE	@varGsID			varchar(15)
DECLARE	@varStID			varchar(15)

DECLARE	@varBGN08			varchar(2)

DECLARE	@varCurrentDate			varchar(30)

/*
DECLARE	@intEmployersID 		as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
SELECT	@intEmployersID 		= 24, 
		@intJobsID 		= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 0,
		@intAuditMode		= 0
*/

SET NOCOUNT ON

--SET	@varIsaID = '000000001'
EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
SET	@varStID = '0001'

/*
IF	@intAuditMode IS NULL
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

SET	@varBGN08 = ''
IF	@intAuditMode = 1
	SET	@varBGN08 = '4'
ELSE
	IF @intAuditMode = 0
		SET @varBGN08 = '2'
*/
SET	@varBGN08 = '4'

/*************************************************************************
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = '30', 
										@varISA06 = '01-0278678', 
										@varISA07 = '30', 
										@varISA08 = '411289245', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '0', 
										@varISA16 = '>'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '01-0278678', 
										@varGS03 = 'CES', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varBGN01 = '00', 
						@varBGN08 = @varBGN08, 
						@intSendTimeCode = 1, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID
						
/*********************
	BGN
*********************/
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = 'PHOENIXF', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
/*
EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '007',
											@varDTP03			= '20000101',
											@numIsaRecordID = @numIsaRecordID, 
											@numGsRecordID = @numGsRecordID, 
											@numStRecordID = @numStRecordID, 
											@numParentRecordID = @numStRecordID
*/
/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'Phoenix Life Insurance Company',	--@varN102, 
										'FI', 			--@varN103, 
										'06-0493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'', --@varN102, 
										'FI',			--@varN103, 
										'411289245',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'01-0278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							1


/***************
Move the Dep up to the Subscriber if they don't have a Subscriber in the File
***************/
UPDATE	DO
SET		SubscriberMapperID = DO.MapperID,
		INS01_Yes_No_Cond_Resp_Code = 'Y'
FROM	DataOut834INS DO
		LEFT JOIN DataOut834INS DO2
			ON 	DO.mapJobsID = DO2.mapJobsID
			AND 	DO.PersonsMapperID = DO2.PersonsMapperID
			AND 	DO.MapperID != DO2.MapperID
			AND 	DO2.DependentsMapperID IS NULL
WHERE	DO.mapJobsID = @intJobsID
AND		DO.DependentsMapperID IS NOT NULL
AND		DO2.mapJobsID IS NULL


UPDATE	DO
SET		REF02_Reference_Ident = D.DependentSSN
FROM	DataOut834REF DO
		INNER JOIN DataOut834INS DOINS
			ON 	DO.mapJobsID = DOINS.mapJobsID
			AND 	DO.MapperID = DOINS.MapperID
		INNER JOIN DataOutSingleBAFFDependents D
			ON 	DO.mapJobsID = D.mapJobsID
			AND 	DO.MapperID = D.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DOINS.SubscriberMapperID != DOINS.PersonsMapperID


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
							@intJobsID

/************
Update the Address for State = 'FC' People
************/
UPDATE	DON3
SET		IncludeInFile = 99
FROM	DataOut834N3 DON3
		INNER JOIN DataOut834N4 DON4
			ON 	DON3.mapJobsID = DON4.mapJobsID
			AND 	DON3.MapperID = DON4.MapperID
			AND 	DON3.mapLoopID = DON4.mapLoopID
WHERE	DON3.mapJobsID = @intJobsID
AND		DON3.mapSegmentID = 17
AND		DON4.mapSegmentID = 18
AND		DON3.N302_Address_Information NOT LIKE '%WEST INDIES'
AND		DON4.N402_State_Or_Prov_Code = 'FC'

UPDATE	DON4
SET		IncludeInFile = 99
FROM	DataOut834N3 DON3
		INNER JOIN DataOut834N4 DON4
			ON 	DON3.mapJobsID = DON4.mapJobsID
			AND 	DON3.MapperID = DON4.MapperID
			AND 	DON3.mapLoopID = DON4.mapLoopID
WHERE	DON4.mapJobsID = @intJobsID
AND		DON3.mapSegmentID = 17
AND		DON4.mapSegmentID = 18
AND		DON3.N302_Address_Information NOT LIKE '%WEST INDIES'
AND		DON4.N402_State_Or_Prov_Code = 'FC'


/***************************************/
/*** Update the Reporting Code ***/
/***************************************/
--Update the DOB
UPDATE 	DO
SET 	HD02_Maintain_Reason_Code = NULL
FROM 	DataOut834HD DO
WHERE 	DO.mapJobsID = @intJobsID
AND		ISDATE(HD02_Maintain_Reason_Code) = 0

UPDATE 	DO
SET 	HD02_Maintain_Reason_Code = dbo.CalcAge(DO.HD02_Maintain_Reason_Code,GetDate())
FROM 	DataOut834HD DO
WHERE 	DO.mapJobsID = @intJobsID
AND		ISDATE(HD02_Maintain_Reason_Code) = 1

------------------------------------------
--Update the Items that are NOT using Org1
------------------------------------------
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.OrgField3 = carUHC.Org3
WHERE 	DO.mapJobsID = @intJobsID
AND 	CAST(HD02_Maintain_Reason_Code as int) >= carUHC.MinAge
AND 	CAST(HD02_Maintain_Reason_Code as int) <= carUHC.MaxAge
AND 	carUHC.UseOrg1 = 0

UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.OrgField3 = carUHC.Org3
		INNER JOIN DataOut834INS DOINS
			ON 	DO.mapJobsID = DOINS.mapJobsID
			AND 	DO.MapperID = DOINS.MapperID
WHERE 	DO.mapJobsID = @intJobsID
AND		DOINS.INS02_Individual_Relat_Code IN (2,4)
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND 	carUHC.UseOrg1 = 0


--------------------------------------	
--Update the Items that ARE using Org1
--------------------------------------
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.OrgField3 = carUHC.Org3
			AND 	EM.OrgField1 = carUHC.Org1
WHERE 	DO.mapJobsID = @intJobsID
AND 	CAST(HD02_Maintain_Reason_Code as int) >= carUHC.MinAge
AND 	CAST(HD02_Maintain_Reason_Code as int) <= carUHC.MaxAge
AND 	carUHC.UseOrg1 = 1
	

UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.OrgField3 = carUHC.Org3
			AND 	EM.OrgField1 = carUHC.Org1
		INNER JOIN DataOut834INS DOINS
			ON 	DO.mapJobsID = DOINS.mapJobsID
			AND 	DO.MapperID = DOINS.MapperID
WHERE 	DO.mapJobsID = @intJobsID
AND		DOINS.INS02_Individual_Relat_Code IN (2,4)
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND 	carUHC.UseOrg1 = 1


------------------------------------------
--Update the Items that have OrgField3 = 6
------------------------------------------
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND 	CAST(HD02_Maintain_Reason_Code as int) >= carUHC.MinAge
AND 	CAST(HD02_Maintain_Reason_Code as int) <= carUHC.MaxAge
AND 	carUHC.UseOrg1 = 0
AND 	carUHC.Org3 = 1
AND 	EM.OrgField3 = 6
	

UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
		INNER JOIN DataOut834INS DOINS
			ON 	DO.mapJobsID = DOINS.mapJobsID
			AND 	DO.MapperID = DOINS.MapperID
WHERE 	DO.mapJobsID = @intJobsID
AND		DOINS.INS02_Individual_Relat_Code IN (2,4)
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND 	carUHC.UseOrg1 = 0
AND 	carUHC.Org3 = 1
AND 	EM.OrgField3 = 6


--Update the Items where the Employee is not in one of the Plans, but the Dependents are.	
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = '8888' + '8888'
FROM 	DataOut834HD DO
WHERE 	DO.OptionBAFFCode NOT IN (1,2,3,4,5,10,11,14,15,16,17,18)
AND 	DO.IsSubscriber = 1	--The Employee
AND 	DO.mapJobsID = @intJobsID
	

--Update the Dependents with NULL Reporting Code and Plan Variation with the Employee's
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = DOEM.HD04_Plan_Cvrg_Description
FROM 	DataOut834HD DO
		INNER JOIN DataOut834HD DOEM
			ON 	DO.mapJobsID = DOEM.mapJobsID
			AND 	DO.PersonsMapperID = DOEM.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.IsSubscriber = 0		--Dependent
AND		DOEM.IsSubscriber = 1	--Employee
AND		DO.HD04_Plan_Cvrg_Description IS NULL

--------------------------------------------------------
--Update the Records with the Medicare BeginDate
--------------------------------------------------------
--Use Org
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.OrgField3 = carUHC.Org3
WHERE 	DO.mapJobsID = @intJobsID
AND		(
			(	
				EM.MedicareABeginDate IS NOT NULL
			AND	EM.MedicareAEndDate IS NULL
			)
		OR
			(
				EM.MedicareBBegindate IS NOT NULL
			AND	EM.MedicareBEndDate IS NULL
			)
		)
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND 	carUHC.UseOrg1 = 0

--Not Use Org
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.OrgField3 = carUHC.Org3
			AND 	EM.OrgField1 = carUHC.Org1
WHERE 	DO.mapJobsID = @intJobsID
AND		(
			(	
				EM.MedicareABeginDate IS NOT NULL
			AND	EM.MedicareAEndDate IS NULL
			)
		OR
			(
				EM.MedicareBBegindate IS NOT NULL
			AND	EM.MedicareBEndDate IS NULL
			)
		)
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND 	carUHC.UseOrg1 = 1

--Org3 = 6
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
WHERE 	DO.mapJobsID = @intJobsID
AND 	carUHC.UseOrg1 = 0
AND 	carUHC.Org3 = 1
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND		(
			(	
				EM.MedicareABeginDate IS NOT NULL
			AND	EM.MedicareAEndDate IS NULL
			)
		OR
			(
				EM.MedicareBBegindate IS NOT NULL
			AND	EM.MedicareBEndDate IS NULL
			)
		)
AND 	EM.OrgField3 = 6


--------------------------------------------------------
--Update the Records Using the Class
--------------------------------------------------------
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = PlanVariation + ReportingCode
FROM 	DataOut834HD DO
		INNER JOIN DataOutSingleBAFFEmployees EM
			ON 	DO.mapJobsID = EM.mapJobsID
			AND	DO.PersonsMapperID = EM.PersonsMapperID
		INNER JOIN carC01UHCPlanReportingCode carUHC 
			ON 	DO.mapEmployersID = carUHC.mapEmployersID
			AND 	EM.LocationName = carUHC.Location
			AND 	DO.OptionBAFFCode = carUHC.BAOptionsID
			AND 	EM.ClassID = carUHC.ClassID
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.HD04_Plan_Cvrg_Description IS NULL
AND 	carUHC.UseClass = 1

/***********
	Add the TT to the End - because this is the Medical Record
***********/
UPDATE 	DO
SET 	HD04_Plan_Cvrg_Description = DO.HD04_Plan_Cvrg_Description + 'TT'
FROM 	DataOut834HD DO
WHERE 	DO.mapJobsID = @intJobsID
AND		DO.HD04_Plan_Cvrg_Description IS NOT NULL


--Clear the DOB Info
UPDATE 	DO
SET 	HD02_Maintain_Reason_Code = NULL
FROM 	DataOut834HD DO
WHERE 	DO.mapJobsID = @intJobsID

/**** Create the Duplicate Records for the RX ******/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							2

/***************************************/
/*** Update the Reporting Code ***/
/***************************************/

--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intFileLoadLogID,
									@intAuditMode
							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varGE02 = @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numParentRecordID = @numGsRecordID--@numIsaRecordID

/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varIEA02 = @varIsaID,
						@numIsaRecordID = @numIsaRecordID




/************************
Update the RecordID's (ParentRecordID)
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8 --8 is the INS Loop

EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID
								

--Archive the data in the Tables
EXEC sp_br_Archive834DataOut		@intJobsID,
									@intTestMode


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Invalid NULL for AuditMode'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
