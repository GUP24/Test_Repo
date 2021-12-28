CREATE procedure stage.sp_dt_Out_GetCampusConsolidatedPerCovTableEmployerKey_Truncate 
		(
			@intEmployersId 	int,
			@intJobsId 			int,
			@intFileLoadLogID 	int,
			@intPrintSQLOnly int = 0
		)
			     
/******************************************************************
Purpose :   This will move the Consolidated Person Coverage Information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created

			Hung Bui				07/17/2001	1) Dropped LinkedServer
												2) Add LinkedServer
												3) Using variable names for ServerName, DatabaseName, UserName and Password

			Christopher Richards	07/26/2001	--Reads the Direction of the Load to grab the Source or Dest Server
												--Changed the Delete statement of the mapperCampus Tables so that just
													the records for the mapEmployersID and mapJobs ID are Deleted

			Christopher Richards	5/9/2002	4.0 Compliant

			Christopher Richards 	7/18/2002	4.5 Compatible 		

			Hung Bui				03/25/2003	5.0 Compatible 		

			Nathan Johnson			03/16/2005	Added 'PC.mapJobsID = @intJobsID' to the WHERE clause, for Concurrency.
												Also sdded code to delete from the Consolidated tables in Campus once 
												the data's been moved to Mapper.

												Nathan Johnson		03/24/2005	Modified
												Removed the code added on 3/16 that cleans out the consolidated PC table
												in Campus, and moved it to the DataTransfer proc for Consolidated DC 
												(because the PC data needs to be there for a join).

			Thuy Bui				06/07/2005	6.6
			
			Thuy Bui				06/22/2005	Set ConfirmationFlag to NULL
			
			Richard W Collins		08/23/2005	Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)
DECLARE	@varReturn 		varchar(255)
DECLARE	@varProdOptJ	varchar(1000)
DECLARE	@varProdOptW	varchar(1000)

/*
DECLARE	@intEmployersId 	int,
		@intJobsId 			int,
		@intFileLoadLogID 	int

SELECT	@intEmployersId 	= xxx,
		@intJobsId 			= xxx,
		@intFileLoadLogID 	= -1
*/

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT


--Set the Defaults
SET	@varProdOptJ	= ''
SET	@varProdOptW 	= ''


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NoTermProdOpt', @varReturn OUTPUT


IF	ISNULL(@varReturn,0) = 1
	BEGIN
		SET	@varProdOptJ = '
							INNER JOIN ' + @varLSPrefix + '[Products] PROD 	ON 	PC.EmployersID 	= 	PROD.EmployersID
																			AND	PC.ProductsID 	= 	PROD.ProductsID
							INNER JOIN ' + @varLSPrefix + '[Options] OPT 	ON 	PC.EmployersID 	= 	OPT.EmployersID
																			AND	PC.OptionsID 	= 	OPT.OptionsID
							'
		SET	@varProdOptW = '
							AND		(	
											PROD.ProductTerminationDate IS NULL
										OR	PROD.ProductTerminationDate > GetDate()
										OR	PROD.GrandFatherProductFlag = 1
									)
							AND		(
											OPT.OptionTerminationDate IS NULL
										OR	OPT.OptionTerminationDate > GETDATE()
										OR	OPT.GrandFatherOptionFlag = 1
									)
							'

	/*	
		SET	@varProdOptW = '
							AND		(	PROD.ProductTerminationDate IS NULL
									OR	PROD.ProductTerminationDate > GetDate()
									OR	(
											PROD.ProductTerminationDate < GetDate()
										AND	PROD.GrandFatherProductFlag = 1
										)								
									)
							AND		(
										OPT.OptionTerminationDate IS NULL
									OR	OPT.OptionTerminationDate > GETDATE()
										(
											OPT.OptionTerminationDate < GETDATE()
										AND	OPT.GrandFatherOptionFlag = 1
										)
									)
							'
	*/
	END



/*Delete the old records first */
DELETE FROM PersonCoverageCampus


/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
	INSERT 	INTO [dbo].[PersonCoverageCampus]
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[PayPeriodCostPre],
			[PayPeriodCostPost],
			[GoalAmount],
			[MonthlyCostPre],
			[MonthlyCostPost],
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[Rate],
			[RatePer],
			[TaxFlag],
			[BillingCode],
			[ReasonID],
			[ReasonText],
			[PriorCoverageMonth],
			[ConfirmationFlag],
			[ConfirmationDateTime],
			[DataChangeDate],
			[AuditLogonID],
			[Credits],
			[OriginalVolume],
			[VolumeAge],
			[PaidThroughDate],
			[ChangeFlag]
			)
	SELECT 	
			DISTINCT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			PC.[PersonsCoverageID],                                            	-- [PersonsCoverageID]
			Null,                                      							-- [CampusPersonsCoverageID]
			PC.[PersonsID],                                                    	-- [PersonsID]
			Null,                                      							-- [CampusPersonsID]
			PC.[ProductsID],                                                   	-- [ProductsID]
			PC.[OptionsID],                                                    	-- [OptionsID]
			PC.[EmployersID],                                                  	-- [EmployersID]
			PC.[eeCoverageLevelsID],                                           	-- [eeCoverageLevelsID]
			PC.[CoverageBeginDate],                                            	-- [CoverageBeginDate]
			PC.[CoverageChangeDate],                                           	-- [CoverageChangeDate]
			PC.[CoverageEndDate],                                              	-- [CoverageEndDate]
			PC.[TerminationAssignmentDate],                                    	-- [TerminationAssignmentDate]
			PC.[ProductStartDate],                                             	-- [ProductStartDate]
			PC.[CarrierStartDate],                                             	-- [CarrierStartDate]
			PC.[CarrierTerminationDate],                                       	-- [CarrierTerminationDate]
			PC.[ProdOptCovTerminationDate],                                    	-- [ProdOptCovTerminationDate]
			PC.[CoverageCostChangeDate],                                       	-- [CoverageCostChangeDate]
			PC.[PseudoSSN],                                                    	-- [PseudoSSN]
			PC.[eeElectionTypeID],                                             	-- [eeElectionTypeID]
			PC.[eeEventID],                                                    	-- [eeEventID]
			PC.[EventDate],                                                    	-- [EventDate]
			PC.[PCPName1],                                                     	-- [PCPName1]
			PC.[PCPName2],                                                     	-- [PCPName2]
			PC.[EstPCP1Patient],                                               	-- [EstPCP1Patient]
			PC.[EstPCP2Patient],                                               	-- [EstPCP2Patient]
			PC.[AssignmentDate],                                               	-- [AssignmentDate]
			PC.[PayPeriodCostPre],                                             	-- [PayPeriodCostPre]
			PC.[PayPeriodCostPost],                                            	-- [PayPeriodCostPost]
			PC.[GoalAmount],                                                   	-- [GoalAmount]
			PC.[MonthlyCostPre],                                               	-- [MonthlyCostPre]
			PC.[MonthlyCostPost],                                              	-- [MonthlyCostPost]
			PC.[MonthlyPremium],                                               	-- [MonthlyPremium]
			PC.[Volume],                                                       	-- [Volume]
			PC.[EmployerKey],                                                  	-- [EmployerKey]
			PC.[Rate],                                                         	-- [Rate]
			PC.[RatePer],                                                      	-- [RatePer]
			PC.[TaxFlag],                                                      	-- [TaxFlag]
			PC.[BillingCode],                                                  	-- [BillingCode]
			PC.[ReasonID],                                                     	-- [ReasonID]
			PC.[ReasonText],                                                   	-- [ReasonText]
			PC.[PriorCoverageMonth],                                           	-- [PriorCoverageMonth]
			Null,                                             					-- [ConfirmationFlag]
			Null,                                         					  	-- [ConfirmationDateTime]
			PC.[DataChangeDate],                                               	-- [DataChangeDate]
			PC.[AuditLogonID],                                              	-- [AuditLogonID]
			PC.[Credits],
			PC.[OriginalVolume],
			PC.[VolumeAge],
			PC.[PaidThroughDate],
			Null																-- [ChangeFlag]
			'

SELECT @varSql = @varSql + ' 
	FROM 	' + @varLSPrefix + '[ConsolidatedPerCoverage] PC
			INNER JOIN ' + @varLSPrefix + '[Persons] P 				ON 	P.[EmployersID] 			= 	PC.[EmployersID]
																	AND	P.[PersonsID] 				= 	PC.[PersonsID]
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																	AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
			INNER JOIN ' + @varLSPrefix + '[Employers] E 			ON 	E.[EmployersID] 			= 	EL.[EmployersID]
			' + @varProdOptJ + '
	WHERE 	E.[EmployerKey] 	= 	''' + CONVERT(varchar, @intEmployersID) + '''
	AND		PC.[mapJobsID] 		= 	' + cast(@intJobsID as varchar) + '
	AND		EL.[LocationFlag] 	= 	0' + @varProdOptW


	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)
	

/**
Update the Psuedo SSN, and the PCP info
**/
UPDATE	DO
SET		PseudoSSN = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PseudoSSN))) = 0 THEN NULL
				ELSE PseudoSSN
			END,
		PCPName1 = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PCPName1))) = 0 THEN NULL
				ELSE PCPName1
			END,
		PCPName2 = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PCPName2))) = 0 THEN NULL
				ELSE PCPName2
			END
FROM	PersonCoverageCampus DO
WHERE	mapJobsID = @intJobsID


IF @@ERROR <> 0 
		BEGIN
			SELECT @intErrNo  = 0
			GOTO ERRHANDLER
		END

RETURN

ERRHANDLER:
   IF @intErrNo = 0
		begin		
	     	RAISERROR('New records could not be inserted into PersonCoverageCAMPUS table.', 16, 1)
   		end 





go
dba.stagetodbo
go
