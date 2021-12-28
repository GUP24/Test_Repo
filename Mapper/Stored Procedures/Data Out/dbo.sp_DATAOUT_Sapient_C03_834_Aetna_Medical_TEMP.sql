create procedure stage.sp_DATAOUT_Sapient_C03_834_Aetna_Medical_TEMP
								(
								@intEmployersID 	as int, 
								@intJobsID 		as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	834 DataOut for Sapent C03 Aetna-Medical

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Hung Bui		08/20/2002

History:	Nathan Johnson		09/13/2004	Created
		
		Richard Collins		09/20/2004	Modified
		Added code to overwrite INS03 to 021 and INS04 to 20 per
		TD #1572
		
		Richard Collins		09/21/2004	Modified	
		Updated HD04 Logic per TD #1572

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
DECLARE	@varFileEffectiveDate		varchar(30)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

--SET	@varIsaID = '000000001'
EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
SET	@varStID = '0001'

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
					@varISA02 = '          ', 
					@varISA03 = '00', 
					@varISA04 = '          ', 
					@varISA05 = '30', 
					@varISA06 = '62-1848256', 
					@varISA07 = '30', 
					@varISA08 = '62-1848256', 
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
					@varGS02 = '62-1848256', 
					@varGS03 = '62-1848256', 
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
							@varREF02 = '0299216+  +', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01			= '007',
						-- @varDTP03			= '20000101',
						@varDTP03			= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'AETNA', 		--@varN102, 
					'FI', 			--@varN103, 
					'043130648', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

					
/*******************
1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'AETNA',			--@varN102,  ---not in spec!
					'FI',			--@varN103, 
					'953402799',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',				--@varN101, 
					'BenefitAmerica, Inc.',		--@varN102, 
					'FI',				--@varN103, 
					'621848256',			--@varN104, 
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


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
							@intJobsID






/* Added on 6/29/2004 by RWC  */
/* To manaully set Coverage Level Code per CG */

/*
-- Employee
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'EMP'
Where HD05_Coverage_Level_Code ='1'
And mapjobsID = @intjobsID

-- Family
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'FAM'
Where HD05_Coverage_Level_Code ='25'
And mapjobsID = @intjobsID
*/

-- Employee + Spouse
-- Coverage level 4, DependentID = 2
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'ESP'
Where HD05_Coverage_Level_Code ='E1D'
And mapjobsID = @intjobsID
And PersonsID in
(
       Select BAFFEM.PersonsID
       FROM DataOutSingleBAFFEmployees BAFFEM
         INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
           ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
           AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID = 2
       AND   BAFFEM.mapJobsID = @intJobsID
)

--Employee + 1
--Coverage level 4, DependentID <> 2
/*
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'E1D' 
Where 	HD05_Coverage_Level_Code ='4'
And mapjobsID = @intjobsID
*/
/*
And PersonsID in
(
   Select BAFFEM.PersonsID
   FROM DataOutSingleBAFFEmployees BAFFEM
     INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
         ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
         AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID <> 2
       AND   BAFFEM.mapJobsID = @intJobsID   
)
*/





-- Update the codes for the Dependents as well.
UPDATE	HD_Dep
SET	HD05_Coverage_Level_Code = HD_Sub.HD05_Coverage_Level_Code
FROM	DataOut834HD HD_Sub
JOIN	DataOut834HD HD_Dep 	on  HD_Sub.mapJobsID = HD_Dep.mapJobsID 
				and HD_Sub.SubscriberMapperID = HD_Dep.SubscriberMapperID 
				and HD_Sub.IsSubscriber = 1
				and HD_Dep.IsSubscriber = 0
WHERE HD_Sub.mapJobsID = @intJobsID



-- Set BGN05 to NULL
UPDATE	DataOut834BGN
SET	BGN05_Time_Code = NULL
WHERE	mapJobsID = @intJobsID


--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode
							

-- Custom updates for HD01 and INS03
update	HD
set 	HD01_Maintenance_Type_Code = 	case 	IsNull(case when DTP349.DTP03_Date_Time_Period is not null then 'T' else null end, 
						IsNull(HD.ActionFlag,
						IsNull(DTP348.ActionFlag, 
						IsNull(DTP303.ActionFlag, ''))))
					when ''  then '021' 
					when 'N' then '021' 
					when 'C' then '001' 
					when 'T' then '024' 
					else HD.HD01_Maintenance_Type_Code end
from DataOut834HD HD
left outer join DataOut834DTP DTP348 
	on HD.mapJobsID = DTP348.mapJobsID
	and HD.MapperID = DTP348.MapperID
--	and HD.mapDMTableID = dbo.ParentDMTableID(DTP348.mapDMTableID, DEFAULT)
	and DTP348.DTP01_Date_Time_Qualifier = '348'
left outer join DataOut834DTP DTP349
	on HD.mapJobsID = DTP349.mapJobsID
	and HD.MapperID = DTP349.MapperID
--	and HD.mapDMTableID = dbo.ParentDMTableID(DTP349.mapDMTableID, DEFAULT)
	and DTP349.DTP01_Date_Time_Qualifier = '349'
left outer join DataOut834DTP DTP303
	on HD.mapJobsID = DTP303.mapJobsID
	and HD.MapperID = DTP303.MapperID
--	and HD.mapDMTableID = dbo.ParentDMTableID(DTP303.mapDMTableID, DEFAULT)
	and DTP303.DTP01_Date_Time_Qualifier = '303'
where HD.mapJobsID = @intJobsID
and 	HD.IncludeInFile = 1

update	INS
set	INS03_Maintenance_Type_Code = HD.HD01_Maintenance_Type_Code
from 	DataOut834INS INS
join 	DataOut834HD HD
	on INS.mapJobsID = HD.mapJobsID
	and INS.MapperID = HD.MapperID
where 	INS.mapJobsID = @intJobsID
and 	INS.IncludeInFile = 1


/* Manually Overwrite the INS03 to 021 and the INS04 to 20 per TD #1572 */

UPDATE	DataOut834INS
SET	INS03_Maintenance_Type_Code = '021',
	INS04_Maintain_Reason_Code = '20'
FROM	DataOut834INS
WHERE	mapJobsID = @intJobsID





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
