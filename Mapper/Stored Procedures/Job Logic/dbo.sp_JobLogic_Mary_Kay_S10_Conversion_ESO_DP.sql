   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_JobLogic_Mary_Kay_S10_Conversion_ESO_DP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_JobLogic_Mary_Kay_S10_Conversion_ESO_DP]
GO



CREATE PROCEDURE [dbo].[sp_JobLogic_Mary_Kay_S10_Conversion_ESO_DP]
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from Mary Kay to Unum ESO for Conversions

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				10/22/2004

History:	Thuy Bui				10/22/2004	Created

			Thuy Bui				10/25/2004	For any product with option id 99 (opt out) - 
												do not need to report volumes and coverage dates. (I will update ISD.)

			Thuy Bui				12/27/2004	Document Revision # 2005.01
												Created By: Connie J. Chang
												On: 12/17/2004
												Details: Interface needs to create 2 separate files one for port and one 
												for convert.  Also, adding logic for class change event.  Updated email 
												addresses.

			Thuy Bui				01/20/2005	Document Revision # 2005.04
												Created By: Connie J. Chang
												On: 1/18/2005
												Details:  Updated inclusion/exclusion criteria for class change event.  
												Also updated fields on the record layout.  The file should be report the 
												volumes and dates for the coverages that were lost due to termination or 
												class change event.  Do not need to report product id 7 volumes or dates.
												Updated EE termination date logic to populate with EventDate.

			Thuy Bui				02/07/2005	Connie Chang <cchang>, 2/7/2005: 
												We are getting closer. On the Port file -- if the person did not have a 
												particular option (i.e. volume = 0) then leave the fields associated with 
												that product blank. You do not need to report the 0 volume.
												
			Richard W Collins		04/07/2005	Commmented out code setting filename to date per TD #3740
			
			Thuy Bui				04/13/2005	There are now 2 interfaces: C02 for CNV & C06 for PRT
			
			Richard W Collins		07/08/2005	Added the following logic per TD #4362
												* For eeEventID 22, if current class id is 1, 2, 3, 4, 5 or 6, then do not include them on the file.
												
			Thuy Bui				11/14/2005	TD #491 - MKI-C02-Port file to ESO: Logic update, must be done before H01 can load
												Per ESO only product 13 will be sent, ISD reflects that and also how to assign the Coverage End Date fields.
												
			Thuy Bui				11/15/2005	Per conversation w/ Eric, remove all reference w/ regard to event id												
			
			Thuy Bui				11/16/2005	A complete overhaul of the interface according to the new ISD rev 2005.18
			
			Thuy Bui				11/18/2005	Modified logic according to the new ISD rev 2005.19
			
			Richard W Collins		02/14/2006	TD #1081, Added code to address the issue where Termination dates not showing for some records.
			
			Richard W Collins		06/30/2006	Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 65
SET		@intJobsID 			= 677
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Mary_Kay_S10_Conversion_ESO_DP]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 65
	SET		@intJobsID 			= 677
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Mary_Kay_S10_Conversion_ESO_DP'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
		Award AD&D
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_ADD_Volume] 					= 	PC.[Volume],
		[EE_Basic_ADD_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode7]						=	PROD.[EmployerKey],
		[OptionBAFFCode7]						=	OPT.[EmployerKey],
		[eeEventID]								=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'7'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'CNV'


/*************************************************************************
		Award Life
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] 					= 	PC.[Volume],
		[EE_Basic_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode13]						=	PROD.[EmployerKey],
		[OptionBAFFCode13]						=	OPT.[EmployerKey],
		[eeEventID]								=	PC.[eeEventID]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[Service_Indicator]	=	'CNV'



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		EE_Salary
*************************************************************************/
UPDATE	DO
SET		[EE_Salary] = LEFT([EE_Salary], CHARINDEX('.', DO.[EE_Salary]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Salary]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Salary])	> 	0


/*************************************************************************
		Volume
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] = LEFT([EE_Basic_Life_Volume], CHARINDEX('.', DO.[EE_Basic_Life_Volume]) - 1)
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Basic_Life_Volume]	IS 	NOT NULL
AND		CHARINDEX('.', DO.[EE_Basic_Life_Volume])	> 	0


/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN [EE_Country]
				ELSE 'USA'
			END
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Birth_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Hire_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',	101



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		/*********************************************
				Flag the New Records with a N
				TD #1081 - Modified @vcAdditionalClause to include Product 7 and 13
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
													AND A.[Service_Indicator]	=	B.[Service_Indicator]
													AND ISNULL(A.[ProductBAFFCode7], '''')   = ISNULL(B.[ProductBAFFCode7], '''')
													AND ISNULL(A.[ProductBAFFCode13], '''')  = ISNULL(B.[ProductBAFFCode13], '''')

												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999


		*/
		
		/**********************************************************************************************	
				Customized change tracking
		**********************************************************************************************/
		/*************************************************************************
				Update Award AD&D information when a person coverage end date changed 
				from empty to a valid date
		*************************************************************************/
		UPDATE	DO
		SET		--[EE_Basic_ADD_Volume] 					= 	ADO.[EE_Basic_ADD_Volume],
				--[EE_Basic_ADD_Effective_Date] 			= 	ADO.[EE_Basic_ADD_Effective_Date],
				[EE_Basic_ADD_Effective_Date] 			= 	CONVERT(varchar, PC.[CoverageChangeDate], 101),
				[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	CONVERT(varchar, PC.[CoverageEndDate], 101),
				[EE_Termination_Date]					= 	CONVERT(varchar, PC.[CoverageEndDate], 101),
				[ActionFlag]							=   'C'
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN PersonCoverage50 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD					ON	PROD.[ProductsID]	=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]	=	'7'
				INNER JOIN camOptions		AS OPT					ON	OPT.[ProductsID]	=	PC.[ProductsID]
																	AND	OPT.[OptionsID]		=	PC.[OptionsID]
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]		=	DO.[MapperID]
																	AND	ISNULL(ADO.[ProductBAFFCode7], '')	= ISNULL(DO.[ProductBAFFCode7], '')
																	AND	ADO.[Service_Indicator]	=	DO.[Service_Indicator]	
																	AND	ADO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NULL
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[Service_Indicator]	=	'CNV'
		AND		DO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NOT NULL


		/*************************************************************************
				Update Award Life information when a person changed option or
				when coverage end date changed from empty to a valid date per 
				Inclusion/Exclusion criteria
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_Life_Volume] 					= 	ADO.[EE_Basic_Life_Volume],
				--[EE_Basic_Life_Effective_Date] 			= 	ADO.[EE_Basic_Life_Effective_Date],
				[EE_Basic_Life_Effective_Date] 			= 	CONVERT(varchar, PC.[CoverageChangeDate], 101),
				[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)),
				[EE_Termination_Date]					= 	ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101)),
				[ActionFlag]							=	'C'
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN PersonCoverage50 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD					ON	PROD.[ProductsID]	=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]	=	'13'
				INNER JOIN camOptions		AS OPT					ON	OPT.[ProductsID]	=	PC.[ProductsID]
																	AND	OPT.[OptionsID]		=	PC.[OptionsID]
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND	ADO.[MapperID]		=	DO.[MapperID]
																	AND	ISNULL(ADO.[ProductBAFFCode13], '')	= ISNULL(DO.[ProductBAFFCode13], '')
																	AND	ADO.[Service_Indicator]	=	DO.[Service_Indicator]	
																	AND	(
																			(
																				ISNULL(ADO.[OptionBAFFCode13], '') IN ('1', '2', '3', '4', '5', '6')	AND		
																				ISNULL(DO.[OptionBAFFCode13], '') = '98'
																			) OR
																			(
																				ISNULL(ADO.[OptionBAFFCode13], '') IN ('1', '2', '3', '4', '5', '6')	AND		
																				ISNULL(DO.[OptionBAFFCode13], '') IN ('1', '2', '3', '4', '5', '6')		AND		
																				ADO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NULL						AND	
																				DO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL						
																			)
																		)
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[Service_Indicator]	=	'CNV'


		/*************************************************************************
				TD #1081
				
				Update Award Life or AD&D EE_Termination_Date when a person has an event 22 or 36 and 
				previously had an event other than 22 or 36 (record marked as new)
				
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Termination_Date]					= 	ISNULL(PC.[CoverageEndDate], CONVERT(varchar, DATEADD(d, -1, PC.[CoverageBeginDate]), 101))
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN PersonCoverage50 AS PC					ON	PC.[mapJobsID]		=	DO.[mapJobsID]
																	AND	PC.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN camProducts 		AS PROD					ON	PROD.[ProductsID]	=	PC.[ProductsID]
																	AND	PROD.[EmployerKey]	IN	('7','13')
				INNER JOIN camOptions		AS OPT					ON	OPT.[ProductsID]	=	PC.[ProductsID]
																	AND	OPT.[OptionsID]		=	PC.[OptionsID]
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		AND		DO.[Service_Indicator]	=	'CNV'
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[ErrorFlag] IS NULL
		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 		= 	DO.[MapperID]
																	AND	ADO.[ErrorFlag] 	IS	NULL
																	AND	ADO.[ProductBAFFCode7] IS NOT NULL
																	AND	ADO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NOT NULL
																	AND	ISNULL(ADO.[ProductBAFFCode7], '')	= 	ISNULL(DO.[ProductBAFFCode7], '')
																	AND	ISNULL(ADO.[EE_Basic_ADD_Loss_of_Coverage_Date], '')	= 	ISNULL(DO.[EE_Basic_ADD_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode7] IS NOT NULL
		AND		DO.[EE_Basic_ADD_Loss_of_Coverage_Date] IS NOT NULL


		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN ArchiveDataOutMaryKayC02UnumESO AS ADO	ON 	ADO.[mapJobsID] 	= 	DO.[mapJobsID]
																		AND	ADO.[MapperID] 	= 	DO.[MapperID]
																		AND	ADO.[ErrorFlag] IS	NULL
																		AND	ADO.[ProductBAFFCode13] IS NOT NULL
																		AND	ADO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL
																		AND	ISNULL(ADO.[ProductBAFFCode13], '')		= 	ISNULL(DO.[ProductBAFFCode13], '')
																		AND	ISNULL(ADO.[EE_Basic_Life_Loss_of_Coverage_Date], '')	= 	ISNULL(DO.[EE_Basic_Life_Loss_of_Coverage_Date], '')
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[ErrorFlag] 	IS	NULL
		AND		DO.[ProductBAFFCode13] IS NOT NULL
		AND		DO.[EE_Basic_Life_Loss_of_Coverage_Date] IS NOT NULL
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		/**********************************************************************************************	
				Send only records with eeEventID = 22, 36
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 2
		FROM	DataOutMaryKayC02UnumESO AS DO
		WHERE	DO.[mapJobsID] 	= 	@intJobsID
		AND		DO.[eeEventID]	NOT IN ('22','36')

	END
	

		




/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
SET @varLogMsg = 'Term add-back Formatting'


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',	101

EXEC sp_br_RoundToWholeNumber	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Volume'
EXEC sp_br_RoundToWholeNumber	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Volume'





IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'



/**********************************************************************************************	
		Do not send data if the both of the products volume and loss of coverage date are nulls
		We need to do it here so we can archive the previous information
**********************************************************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag] 	IS	NULL
AND		(
			(
				ISNULL(DO.[EE_Basic_ADD_Volume], '0') 	= '0'	AND
				ISNULL(DO.[EE_Basic_Life_Volume], '0') 	= '0'		
			) OR
			(
				[EE_Basic_Life_Loss_of_Coverage_Date] 	IS NULL AND 
				[EE_Basic_ADD_Loss_of_Coverage_Date] 	IS NULL
			)
		)
*/		
/**********************************************************************************************	
		Send only records with eeEventID = 22, 36
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[eeEventID]	NOT IN ('22','36')
		
/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
/*
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1
*/							
							
/**********************************************************************************************	
		Do not send data of that product if the either of the product volume is 0 or null
**********************************************************************************************/

UPDATE	DO
SET		[EE_Basic_Life_Volume] = NULL,
		[EE_Basic_Life_Effective_Date] = NULL,
		[EE_Basic_Life_Loss_of_Coverage_Date] = NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		(
			ISNULL(DO.[EE_Basic_Life_Volume], '0') = '0' OR
			[EE_Basic_Life_Loss_of_Coverage_Date] IS NULL
		)


UPDATE	DO
SET		[EE_Basic_ADD_Volume] = NULL,
		[EE_Basic_ADD_Effective_Date] = NULL,
		[EE_Basic_ADD_Loss_of_Coverage_Date] = NULL
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		(
			ISNULL(DO.[EE_Basic_ADD_Volume], '0') = '0'	OR
			[EE_Basic_ADD_Loss_of_Coverage_Date] IS NULL
		)

/**********************************************************************************************	
		Send only records with eeEventID = 22, 36
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 5
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[EE_Basic_Life_Volume] IS NULL
AND		DO.[EE_Basic_ADD_Volume] IS NULL
		
/**********************************************************************************************	
		Error out records where both prod 7 and Prod 13 info (vol and dates) are null
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[eeEventID]	NOT IN ('22','36')

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
EXEC sp_br_ZeroPad	@intEmployersID, @intJobsID
					
					
-- Send data in UPPER case
EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'




RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

