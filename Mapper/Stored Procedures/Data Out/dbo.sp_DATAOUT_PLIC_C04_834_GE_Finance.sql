create procedure stage.sp_DATAOUT_PLIC_C04_834_GE_Finance
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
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

Authors	:	Christopher Richards	10/24/2003

History:	Christopher Richards	10/24/2003	Created

		Nathan Johnson		04/30/2004	Modified
		Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

		Nathan Johnson		09/15/2004	Modified
		Added logic to remove terms earlier than 1/1/2004.
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_Interface_Sapient_P02_SemiMonthly_Payroll @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

DECLARE	@varCurrentDate			varchar(30)
DECLARE	@varPlanStartDate		varchar(30)
DECLARE	@dtePlanStartDate		datetime

DECLARE	@varOEFlag				varchar(50)


/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
SELECT	@intEmployersID 	= 49, 
		@intJobsID 			= 421,
		@intFileLoadLogID	= 6000,
		@intTestMode		= 0,
		@intAuditMode		= 0
*/

SET NOCOUNT ON

--SET	@varIsaID = '000000001'
EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
--SET	@varStID = '0001'	--We will use the Default here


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
		
		
/*
Get the PlanStartDate
*/
SELECT	@varPlanStartDate = CONVERT(varchar,ProductPlanStartDate,112),
		@dtePlanStartDate = ProductPlanStartDate
FROM	camProducts
WHERE	EmployerKey = '2'

SELECT	@varPlanStartDate = '1/1/2003',
		@dtePlanStartDate = '1/1/2003'

/**************
Get the OE Flag
**************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'OE_Flag',  	
							@varOEFlag OUTPUT

IF		@varOEFlag IS NULL
		SET	@varOEFlag = '0'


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
										@varISA06 = '010278678', 
										@varISA07 = '30', 
										@varISA08 = '060893662', 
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
										@varGS02 = '010278678', 
										@varGS03 = '060893662', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = DEFAULT,	--@varStID, 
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
													@varREF02 = '000100200', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
IF	@varOEFlag = '1'
	EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
												@varDTP01			= '303',
												@varDTP03			= @varPlanStartDate,
												@numIsaRecordID = @numIsaRecordID, 
												@numGsRecordID = @numGsRecordID, 
												@numStRecordID = @numStRecordID, 
												@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'PHOENIX',	--@varN102, 
										'ZZ', 			--@varN103, 
										'060493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'GE GROUP LIFE ASSURANCE COMPANY', --@varN102, 
										'FI',			--@varN103, 
										'060893662',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							3



							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = DEFAULT,	--@varStID, , 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = DEFAULT,	--@varStID, , 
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
													@varREF02 = '000100300', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
IF	@varOEFlag = '1'
	EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
												@varDTP01			= '303',
												@varDTP03			= @varPlanStartDate,
												@numIsaRecordID = @numIsaRecordID, 
												@numGsRecordID = @numGsRecordID, 
												@numStRecordID = @numStRecordID, 
												@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'PHOENIX',	--@varN102, 
										'ZZ', 			--@varN103, 
										'060493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'GE GROUP LIFE ASSURANCE COMPANY', --@varN102, 
										'FI',			--@varN103, 
										'060893662',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							4



							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = DEFAULT,	--@varStID, , 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = DEFAULT,	--@varStID, , 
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
													@varREF02 = '000100400', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
IF	@varOEFlag = '1'
	EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
												@varDTP01			= '303',
												@varDTP03			= @varPlanStartDate,
												@numIsaRecordID = @numIsaRecordID, 
												@numGsRecordID = @numGsRecordID, 
												@numStRecordID = @numStRecordID, 
												@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'PHOENIX',	--@varN102, 
										'ZZ', 			--@varN103, 
										'060493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'GE GROUP LIFE ASSURANCE COMPANY', --@varN102, 
										'FI',			--@varN103, 
										'060893662',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							5



							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = DEFAULT,	--@varStID, , 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = DEFAULT,	--@varStID, , 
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
													@varREF02 = '000100500', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
IF	@varOEFlag = '1'
	EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
												@varDTP01			= '303',
												@varDTP03			= @varPlanStartDate,
												@numIsaRecordID = @numIsaRecordID, 
												@numGsRecordID = @numGsRecordID, 
												@numStRecordID = @numStRecordID, 
												@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'PHOENIX',	--@varN102, 
										'ZZ', 			--@varN103, 
										'060493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'GE GROUP LIFE ASSURANCE COMPANY', --@varN102, 
										'FI',			--@varN103, 
										'060893662',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							6



							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = DEFAULT,	--@varStID, , 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = DEFAULT,	--@varStID, , 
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
													@varREF02 = '000101100', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
IF	@varOEFlag = '1'
	EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
												@varDTP01			= '303',
												@varDTP03			= @varPlanStartDate,
												@numIsaRecordID = @numIsaRecordID, 
												@numGsRecordID = @numGsRecordID, 
												@numStRecordID = @numStRecordID, 
												@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'PHOENIX',	--@varN102, 
										'ZZ', 			--@varN103, 
										'060493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'GE GROUP LIFE ASSURANCE COMPANY', --@varN102, 
										'FI',			--@varN103, 
										'060893662',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							7



							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = DEFAULT,	--@varStID, , 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = DEFAULT,	--@varStID, , 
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
													@varREF02 = '000101101', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
IF	@varOEFlag = '1'
	EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
												@varDTP01			= '303',
												@varDTP03			= @varPlanStartDate,
												@numIsaRecordID = @numIsaRecordID, 
												@numGsRecordID = @numGsRecordID, 
												@numStRecordID = @numStRecordID, 
												@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'PHOENIX',	--@varN102, 
										'ZZ', 			--@varN103, 
										'060493340', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'GE GROUP LIFE ASSURANCE COMPANY', --@varN102, 
										'FI',			--@varN103, 
										'060893662',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UnumProvident Campus',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							8



							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = DEFAULT,	--@varStID, , 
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



/**************************************************
			Custom Rules
**************************************************/
--Plan Start Date
UPDATE	DO
SET		DTP03_Date_Time_Period = @dtePlanStartDate
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		CAST(DTP03_Date_Time_Period as datetime) < @dtePlanStartDate
AND		(
			(
				mapSegmentID = 14
			AND	DTP01_Date_Time_Qualifier = '356'
			)
		OR
			(
				mapSegmentID = 48
			AND	DTP01_Date_Time_Qualifier = '348'
			)
		)
		
/***************************************************
Error Out the People with Dates < PlanStartDate
***************************************************/
UPDATE	DOHD
SET		IncludeInFile = 98
FROM	DataOut834HD DOHD
		INNER JOIN DataOut834DTP DODTP349
			ON DOHD.mapJobsID = DODTP349.mapJobsID
			AND DOHD.MapperID = DODTP349.MapperID
			AND	DOHD.ProductBAFFCode = DODTP349.ProductBAFFCode
WHERE	DOHD.mapJobsID = @intJobsID
AND		DOHD.mapSegmentID = 47
AND		DODTP349.mapSegmentID = 48
AND		DODTP349.DTP01_Date_Time_Qualifier = '349'
AND		DODTP349.DTP03_Date_Time_Period IS NOT NULL
AND		CAST(DODTP349.DTP03_Date_Time_Period as datetime) < @dtePlanStartDate

UPDATE	DODTP
SET		IncludeInFile = 98
FROM	DataOut834HD DOHD
		INNER JOIN DataOut834DTP DODTP
			ON DOHD.mapJobsID = DODTP.mapJobsID
			AND DOHD.MapperID = DODTP.MapperID
			AND	DOHD.ProductBAFFCode = DODTP.ProductBAFFCode
WHERE	DOHD.mapJobsID = @intJobsID
AND		DOHD.mapSegmentID = 47
AND		DODTP.mapSegmentID = 48
AND		DOHD.IncludeInFile = 98

UPDATE	DOINS
SET		IncludeInFile = 98
FROM	DataOut834INS DOINS
		INNER JOIN DataOut834DTP DODTP357
			ON DOINS.mapJobsID = DODTP357.mapJobsID
			AND DOINS.MapperID = DODTP357.MapperID
			AND	DOINS.ProductBAFFCode = DODTP357.ProductBAFFCode
WHERE	DOINS.mapJobsID = @intJobsID
AND		DOINS.mapSegmentID = 9
AND		DODTP357.mapSegmentID = 14
AND		DODTP357.DTP01_Date_Time_Qualifier = '357'
AND		DODTP357.DTP03_Date_Time_Period IS NOT NULL
AND		CAST(DODTP357.DTP03_Date_Time_Period as datetime) < @dtePlanStartDate

UPDATE	DOINS
SET		IncludeInFile = 98
FROM	DataOut834INS DOINS
		INNER JOIN DataOut834DTP DODTP357
			ON DOINS.mapJobsID = DODTP357.mapJobsID
			AND DOINS.MapperID = DODTP357.MapperID
			AND	DOINS.ProductBAFFCode = DODTP357.ProductBAFFCode
WHERE	DOINS.mapJobsID = @intJobsID
AND		DOINS.mapSegmentID = 9
AND		DODTP357.mapSegmentID = 14
AND		DODTP357.DTP01_Date_Time_Qualifier = '357'
AND		DODTP357.DTP03_Date_Time_Period IS NOT NULL
AND		CAST(DODTP357.DTP03_Date_Time_Period as datetime) < @dtePlanStartDate

CREATE TABLE #tmpTerm
	(mapJobsID int, MapperID uniqueidentifier)

INSERT INTO #tmpTerm
SELECT	DISTINCT
		mapJobsID,
		MapperID
FROM	DataOut834HD
WHERE	mapJobsID = @intJobsID
AND		IncludeInFile != 98

UPDATE	DOINS
SET		IncludeInFile = 98
FROM	DataOut834INS DOINS
		LEFT JOIN #tmpTerm T
			ON DOINS.mapJobsID = T.mapJobsID
			AND DOINS.MapperID = T.MapperID
WHERE	DOINS.mapJobsID = @intJobsID
AND		DOINS.mapSegmentID = 9
AND		T.mapJobsID IS NULL

DROP TABLE #tmpTerm

/*************
Surviving Spouse
*************/
--Create Surviving Spouse Records.
	--Update DE with ActionCode = 'SurvS'
UPDATE	BAFFDE
SET		ActionFlag = 'SurvS'
FROM	DataOutSingleBAFFDependents BAFFDE
		-- <nj>
		INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC
			ON BAFFDC.MapperID = BAFFDE.MapperID
			AND BAFFDC.mapJobsID = BAFFDE.mapJobsID 
		-- </nj>
		INNER JOIN DataOut834INS DOINS
			ON BAFFDE.mapJobsID = DOINS.mapJobsID
			AND BAFFDE.PersonsMapperID = DOINS.MapperID
		INNER JOIN cameeDependentRelation DR
			ON BAFFDE.DependentRelationID = DR.eeDependentRelationID
WHERE	DOINS.mapJobSID = @intJobsID
AND		DOINS.INS12_Date_Time_Period IS NOT NULL
AND		DR.RelationType IN (2,3)
-- <nj>
AND		BAFFDC.ProductsID = 2
-- </nj>


--This will update anyone that we have already sent
UPDATE	DO
SET		IncludeInFile = 101
FROM	DataOut834INS DO
		INNER JOIN ArchiveDataOut834INS ADO
			ON DO.mapJobsID = ADO.mapJobsID
			AND DO.MapperID = ADO.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.INS12_Date_Time_Period IS NOT NULL


--Finally - Generate the DTP Record saying the person is no longer eligible - Record 357
UPDATE	DODTP
SET		DTP03_Date_Time_Period = DOINS.INS12_Date_Time_Period --Set = DeathDate
FROM	DataOut834DTP DODTP
		INNER JOIN DataOut834INS DOINS
			ON DODTP.mapJobsID = DOINS.mapJobsID
			AND DODTP.MapperID = DOINS.MapperID
WHERE	DODTP.mapJobsID = @intJobsID
AND		DODTP.mapSegmentID = 14
AND		DODTP.DTP01_Date_Time_Qualifier = '357'
AND		DOINS.INS12_Date_Time_Period IS NOT NULL
AND		DOINS.IncludeInFile != 101

--Don't include the 6O Segment for and Employee's
UPDATE	DO
SET		IncludeInFile = 101
FROM	DataOut834REF DO
WHERE	mapJobsID = @intJobsID
AND		SubscriberMapperID = PersonsMapperID
AND		mapSegmentID = 12
AND		REF01_Reference_Ident_Qual = '6O'



--Add the records back to the DataOut Tables - Surviving Spouse
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							20

/*************************************************
--Error Records that are invalid for the SurvS
*************************************************/
--	Title
UPDATE	DO
SET		IncludeInFile = 101
FROM	DataOut834REF DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 12
AND		REF01_Reference_Ident_Qual = 'ZZ'
AND		SubscriberMapperID != PersonsMapperID

--EmploymentDate
UPDATE	DO
SET		IncludeInFile = 101
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 14
AND		DTP01_Date_Time_Qualifier IN ('336', '357','337')
AND		SubscriberMapperID != PersonsMapperID


--ERROR anyone that was dead before the Plan Year
UPDATE	DO
SET		IncludeInFile = 101
FROM	DataOut834INS DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.INS12_Date_Time_Period IS NOT NULL
AND		CAST(DO.INS12_Date_Time_Period as datetime) < @dtePlanStartDate

--ERROR anyone that was dead before the Plan Year
UPDATE	DO
SET		IncludeInFile = 101
FROM	DataOut834INS DO
		INNER JOIN DataOut834DTP DODTP
			ON DO.mapJobsID = DODTP.mapJobsID
			AND DO.MapperID = DODTP.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DODTP.mapSegmentID = 14
AND		DODTP.DTP01_Date_Time_Qualifier = '337'
AND		CAST(DODTP.DTP03_Date_Time_Period as datetime) < @dtePlanStartDate
AND		DO.SubscriberMapperID = DO.PersonsMapperID

--Error out all the records for this person in the INS Loop
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
									@intJobsID,
									'DataOut834INS',
									101				--This will delete all records to 101 which match

--Error out all the records for this person in the INS Loop
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
									@intJobsID,
									'DataOut834INS',
									98				--This will delete all records to 101 which match

--Create a Virtual Decimal for the Salary
EXEC sp_br_Seg_ReplaceField			@intJobsID, 47, 'DataOut834HD', 'HD04_Plan_Cvrg_Description', '.', ''


--Conversions
/**
	Covert the Coverage Levels based on the the Relation Type
***/
UPDATE	DO
SET		HD05_Coverage_Level_Code = CASE HD05_Coverage_Level_Code 
										WHEN 4 THEN CASE DR.RelationType
															WHEN 2 THEN 'SPO'
															WHEN 3 THEN 'SPO'
															ELSE 'CHD'
															END
										WHEN 19 THEN CASE DR.RelationType
															WHEN 2 THEN 'SPC'
															WHEN 3 THEN 'SPC'
															ELSE 'CHD'
															END
										WHEN 28 THEN CASE DR.RelationType
															WHEN 2 THEN 'SPC'
															WHEN 3 THEN 'SPC'
															ELSE 'CHD'
															END
										END
FROM	DataOut834HD DO
		INNER JOIN cameeDependentRelation DR
			ON DO.HD06_Count = DR.eeDependentRelationID
WHERE	DO.mapJobsID = @intJobsID
AND		SubscriberMapperID != PersonsMapperID		--Surviving Spouse
AND		ISNUMERIC(HD05_Coverage_Level_Code) = 1

--Clear the HD06 Field
UPDATE	DO
SET		HD06_Count = NULL
FROM	DataOut834HD DO
WHERE	mapJobsID = @intJobsID
AND		HD06_Count IS NOT NULL
			
			
EXEC sp_834_Conversion				@intJobsID

EXEC sp_834_FieldConversion			@intEmployersID, 
									@intJobsID

--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intFileLoadLogID,
									@intAuditMode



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



/*----- 	Remove any term records older than 1/1/2004/         ---------*/

	UPDATE	HD
	SET	IncludeInFile = 88
	FROM	DataOut834HD HD 
	JOIN	DataOut834DTP DTP
		--ON dbo.ParentDMTableID(DTP.mapDMTableID, default) = HD.mapDMTableID
		ON  HD.RecordID = DTP.ParentRecordID
		AND HD.MapperID = DTP.MapperID
		AND HD.mapJobsID = DTP.mapJobsID
	WHERE	HD.mapjobsid = @intJobsID
	AND	DTP.DTP01_Date_Time_Qualifier = '349'
	AND	DTP.DTP03_Date_Time_Period is not null
	AND	cast(DTP.DTP03_Date_Time_Period as datetime) < cast('1/1/2004' as datetime)
	
	update 	DTP
	set	IncludeInFile = 88
	from 	dataout834HD HD
	join 	DataOut834DTP DTP 	on  HD.mapJobsID = DTP.mapJobsID
					and HD.MapperID = DTP.MapperID
					and HD.RecordID = DTP.ParentRecordID
	where 	HD.mapJobsID = @intJobsID 
	and 	HD.IncludeInFile = 88
	and	DTP.IncludeInFile = 1
	
	-- Mark INS for any records who have *ALL* HD segments turned off (i.e., no current coverage).
	UPDATE	INS
	SET	IncludeInFile = 88
	FROM	DataOut834INS INS
	WHERE	INS.mapJobsID = @intJobsID
	AND	INS.MapperID IN
		(
		select Distinct MapperID 
		from DataOut834HD 
		where mapJobsID = @intJobsID
		and MapperID in   	------ Any HD segment is 88 ------------------------
			(			
			select distinct MapperID from DataOut834HD
			where mapjobsid = @intJobsID and IncludeInFile = 88
			)
		and MapperID not in 	------ One or more HD segments is NOT 88 -----------
			(			
			select Distinct MapperID from DataOut834HD
			where mapjobsid = @intJobsID and IncludeinFile <> 88
			)
		)
	
	
	-- Mark INS for records that have a DTP*357 Date older than the check-date.
	UPDATE 	INS
	SET	IncludeInFile = 88
	FROM	DataOut834INS INS
	JOIN	DataOut834DTP DTP 
		ON INS.mapJobsID = DTP.mapJobsID 
		AND INS.MapperID = DTP.MapperID
	WHERE	INS.mapjobsid = @intJobsID
	AND	DTP.DTP01_Date_Time_Qualifier = '357'
	AND	DTP.DTP03_Date_Time_Period is not null
	AND	cast(DTP.DTP03_Date_Time_Period as datetime) < cast('1/1/2004' as datetime)


	-- Remove entire Transaction from the file where INS.IncludeInFile = 88....
	EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
						@intJobsID,
						'DataOut834INS',
						88				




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
