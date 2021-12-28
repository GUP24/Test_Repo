CREATE PROCEDURE stage.sp_TrackChanges_BorderFoods_C02_Stanton_FSA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	2/7/2003

History:	Christopher Richards	2/7/2003	Created

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_MGM	24, 246, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 29
	SET @intJobsID 				= 342
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' AND ISNULL(A.[ProductEmployerKey], '''') = ISNULL(B.[ProductEmployerKey], '''') ',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Update some info based on the Archive
**********************************************************************************************/
-- Get the TerminationDate and CoverageEndDate
UPDATE 	DO
SET 	[TerminationDate] = CASE 
								WHEN P.TerminationDate IS NULL THEN PC.EventDate
								ELSE P.TerminationDate
								END,
		[LossOfCoverageDate] = DATEADD(d,-1, PC.CoverageBeginDate)
FROM	DataOutBorderFoodsC02StantonGroupFSA DO
		INNER JOIN Persons45 P 					ON DO.MapperID = P.MapperID
		INNER JOIN PersonCoverage45 PC			ON P.PersonsID = PC.PersonsID
												AND DO.CampusProductsID = PC.ProductsID
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.TerminationDate IS NULL

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC02StantonGroupFSA', 'TerminationDate', 112


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END



/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC10MGM table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC10MGMHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC10MGM table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC10MGM table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
