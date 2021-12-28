create procedure stage.sp_br_UpdateMultipleProductTerminations
								(
								@intEmployersID 				as int, 
								@intJobsID 						as int,
								@varDOTableName					as varchar(200),
								@varTermDateFieldName 			as varchar(75),
								@intProducts					as int,
								@varAryCoverageIndicationField	as varchar(4000),
								@varAryCoverageEndDateField		as varchar(4000),
								@intDebugPrint					as int = 0
								
								)


AS


/******************************************************************
Purpose :	This Proc update a given table's TermDate based on the Product(s).
			Given a DataOut Table Name, TermDate FieldName from 1...n products CoverageEndDates can be
			compared for each personsID.  Those persons with all active records terming will receive a 
			term date = the greatest of the coverage end dates for all products.

Inputs  :   EmployersID
			JobID
			@varDOTableName 				= 	Name of the DataOutTable - ex. DataOutARESC09UnumVoluntaryLife
			@varTermDateFieldName 			= 	Name of the field in DOTable populated with the greatest term date for those persons fully termed.
			@intProducts 					= 	# of products per DOTable Record.
			@varAryCoverageIndicationField 	= 	String delimited by "," with Product specific field Names in DOTable which must have 
												a value for this to be considered an active product 
			@varAryCoverageEndDateField		=	String delimited by "," with Product specific field Names in DOTable which must have 
												a date value for this product to be considered terminated						
		
Returns :   None

Authors	:	Richard W Collins		03/08/2006

History:	Richard W Collins		03/08/2006		Created		TD #1114 (BAEDI) - New functionality for several jobs

Notes:		

Sample:

DECLARE		@intEmployersID					int
DECLARE		@intJobsID						int
DECLARE 	@varDOTableName					varchar(200)
DECLARE		@varTermDateFieldName			varchar(75)
DECLARE		@intProducts					int
DECLARE		@varAryCoverageIndicationField	varchar(4000)
DECLARE		@varAryCoverageEndDateField		varchar(4000)
DECLARE		@intDebugPrint					int

SET 		@intEmployersID					= 	85
SET			@intJobsID 						= 	861
SET			@varDOTableName					= 	'DataOutARESC09UnumVoluntaryLife'
SET			@varTermDateFieldName			= 	'TermDate'
SET			@intProducts					=	3
SET			@varAryCoverageIndicationField	= 	'EELifeBenefitEffectiveDate,SpouseLifeBenefitEffectiveDate,ChildLifeBenefitEffectiveDate'
SET			@varAryCoverageEndDateField		= 	'EELifeBenefitTermDate,SpouseLifeBenefitTermDate,ChildLifeBenefitTermDate'
SET			@intDebugPrint					=	0
	
exec 		sp_br_UpdateMultipleProductTerminations 	@intEmployersID, @intJobsID, @varDOTableName, @varTermDateFieldName, @intProducts,
														@varAryCoverageIndicationField, @varAryCoverageEndDateField
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varSQL					varchar(8000)
DECLARE @intProductCount		int

/*
	DECLARE @intEmployersID 				int
	DECLARE @intJobsID						int
	DECLARE @varDOTableName					varchar(200)
	DECLARE	@varTermDateFieldName			varchar(75)
	DECLARE	@intProducts					int
	DECLARE	@varAryCoverageIndicationField	varchar(4000)
	DECLARE	@varAryCoverageEndDateField		varchar(4000)
	DECLARE	@intDebugPrint					int
	
	
	SET 	@intEmployersID 				= 	85
	SET 	@intJobsID 						= 	861
	SET		@varDOTableName					= 	'DataOutARESC09UnumVoluntaryLife'
	SET		@varTermDateFieldName			= 	'TermDate'
	SET		@intProducts					=	3
	SET		@varAryCoverageIndicationField	= 	'EELifeBenefitEffectiveDate,SpouseLifeBenefitEffectiveDate,ChildLifeBenefitEffectiveDate'
	SET		@varAryCoverageEndDateField		= 	'EELifeBenefitTermDate,SpouseLifeBenefitTermDate,ChildLifeBenefitTermDate'
	SET		@intDebugPrint					= 	1
*/


SET NOCOUNT ON


/*************************************************************************
	Create a temp table to hold a xtab of the records in the DOTable.
*************************************************************************/
CREATE TABLE #DO
(
	PersonsID	int,
	Product		int, 			 -- Position In string array
	CoverageEndDate datetime
)



/*************************************************************************
	Create a temp table to hold only those PersonsIDs with one or more Active coverages.
	These records will be excluded from the update to DOTable for maxCoverageEndDate
*************************************************************************/
CREATE TABLE #Active
(
	PersonsID	int
)


/*************************************************************************
	Create a temp table to hold only those PersonsIDs MaxCoverageEndDate 
	without any active coverages
*************************************************************************/
CREATE TABLE #Termed
(
	PersonsID int,
	MaxCoverageEndDate datetime
)

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Loop through all products 1...n and populate #DO with Active records 
	and their CoverageEndDate if present from the DOTable.
*************************************************************************/
SET @intProductCount = 0
WHILE @intProductCount < @intProducts
	BEGIN
		SET @intProductCount = @intProductCount + 1
		SET	@varSQL = '	INSERT INTO #DO (PersonsID, Product, CoverageEndDate)
						SELECT 	PersonsID, '	+ cast(@intProductCount as varchar) + ', ' + dbo.mapAryValue(@varAryCoverageEndDateField,@intProductCount,',') + '
						FROM	' + @varDOTableName + ' as tn 
						WHERE  	tn.[mapJobsID] = ' + cast(@intJobsID as varchar) + '
						AND		' + dbo.mapAryValue(@varAryCoverageIndicationField,@intProductCount,',') + ' IS NOT NULL '
		
		IF (@intDebugPrint = 1)
			PRINT (@varSQL)
		ELSE
			EXEC (@varSQL)
	END

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
	Fill Active Temp Table
*************************************************************************/
INSERT INTO #Active (PersonsID)
SELECT 	DISTINCT PersonsID from #DO a
WHERE	a.CoverageEndDate IS NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
	Fill Termed table with personsID and Max coverage end date 
	of all products loaded into #DO 
	
	This table will contain only those PersonsIDs with 
	all elected coverage having CoverageEndDates NOT NULL 
*************************************************************************/
INSERT INTO #Termed (PersonsID, MaxCoverageEndDate) 
SELECT	d.[PersonsID], Max(d.CoverageEndDate)
FROM	#DO d
		LEFT JOIN #Active a
			ON a.[PersonsID] = d.[PersonsID]
WHERE	a.[PersonsID] IS NULL  	
GROUP BY
		d.[PersonsID]


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Update Main DOTable with #Termed
	This will update the TermDate field to the MaxCoverageEndDate
	for only those PersonsIDs with ALL Coverage elected termed.
*************************************************************************/
SET	@varSQL = '	UPDATE tn
				SET		[' + @varTermDateFieldName + '] = t.[MaxCoverageEndDate]
				FROM	' + @varDOTableName + ' as tn 
						INNER JOIN #Termed as t
							ON	t.[PersonsID] = tn.[PersonsID]
				WHERE	tn.[mapJobsID] = ' + cast(@intJobsID as varchar)
				
	
IF (@intDebugPrint = 1)
	PRINT (@varSQL)
ELSE
	EXEC (@varSQL)
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END
	
/*************************************************************************
	Clear up 
*************************************************************************/
DROP TABLE #DO
DROP TABLE #Active
DROP TABLE #Termed

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a problem Creating a #tmp table.'
			WHEN 2 THEN 'Error There was a problem Populating the #DO Table.'
			WHEN 3 THEN 'Error There was a problem Populating the #Active Table.'
			WHEN 4 THEN 'Error There was a problem Populating the #Termed Table.'
			WHEN 5 THEN 'Error There was a problem Updating the Main DOTable.'
			WHEN 6 THEN 'Error There was a problem Dropping a #tmp table.'
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
