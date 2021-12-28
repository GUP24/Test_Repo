create procedure [dbo].[sp_834_FieldConversion_DEBUG]
								(
								@intEmployersID as int, 
								@intJobsID 	as int,
								@intPrintStudentStatusSQL as int = 0
								)


AS


/******************************************************************
Purpose :   This Proc will convert fields in for the 834

Inputs  :   EmployersID, JobID
		
Returns :   None

Authors	:   Christopher Richards		7/17/2003

History:	
	njohnson	04/02/2004
	Added logic to only send INS09 (Student Status Code) for Products
	that have Student Age rules.  Also added code to NOT send PER, N3 or N4
	segments for dependents whose address is the same as the subscriber's.

	njohnson 	04/12/2004
	Added logic to the PER (Member Comm numbers) to NOT create an 'EX' (extension)
	record by truncating the first 10 characters of a PER element if the element
	is 'EM' (email).

	rcollins	05/07/2004
	Added code to replace @varWhereClause1, @varWhereClause2, 
	@varFromClause1, @varFromClause2, from Dynamic @sql String

	njohnson	05/21/2004
	Added code for registry keys DTP303MinDate, DTP348MinDate, and DTP349MinDate

	rcollins	07/8/2004
	Added code to include in file PER records for Dependents with different Home phone or 	 
        Work phone with the 'Same Address as Subscriber' is selected in Campus 

	njohnson	7/19/2004	
	Fixed bug in INS09_Student_Status_Code logic.

	rcollins	7/20/2004
	Fixed bug in varWhereClause1,2 and varFromClause1,2 not having leading @	
	
	rcollins	08/23/2004
	Added code for updating subscribers INS02 element to 18 when INS02 <> 18.
	
	rcollins	03/11/2005
	Added conversion to map CA as Country code for Canadian providences
	
	rcollins	04/04/2005
	Trimmed country code to 3 characters per TD #3690
	
	rcollins	06/06/2005
	Fixed another bug in the INS09 student status code where the age calculation
	was not working at the end of the age range in some cases.  TD #4133
	
	rcollins	07/05/2005
	Changes per TD #3982
	*	If CountryCode is not blank, USA or Canada then Blank State field
	*	Blank phone number / email once formatted if not valid
	*  	Remove punctuation, blanks and hyphen from zip code and ensure zip code is less than 9 characters (Done on 3/18/2005)
	*	Blank INS08 and HD05 if INS01 != 'Y'
	
	rcollins	08/04/2005	
	Per TD #3982
	* INS08 does not have to be blank for the dependents. (INS01 != 'Y')

	Jason Carden	11/8/2005
	Per TD #436
	- Added logic to check minimum length requirements for NM109 and padd
	  with zeros.
	  
	rcollins		01/16/2006
	Added calls to sp_br_DebugPoint
	
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@varRMDashOF	varchar(255)
DECLARE	@varHD01Term	varchar(255)
DECLARE	@varAllUpper	varchar(255)
DECLARE @varDB 			varchar(200)

DECLARE	@uTempMapperID	uniqueidentifier
DECLARE	@intCount		int

-- Added Declares on 5/7/04
DECLARE @varWhereClause1			varchar(255)
DECLARE	@varWhereClause2			varchar(255)
DECLARE	@varFromClause1				varchar(255)
DECLARE	@varFromClause2				varchar(255)
-- End Added Declare mod 5/7/04




exec sp_br_DebugPoint @intEmployersID, @intJobsID, '834FC: Start'

					

--Replace the SSN dashes
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'RemoveDashesFromOF',  	
							@varRMDashOF OUTPUT

IF	@varRMDashOF IS NOT NULL
	IF	LTRIM(RTRIM(@varRMDashOF)) = '1'
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 10, 'DataOut834REF', 'REF02_Reference_Ident', '-', ''

EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, 'DataOut834DTP', 'DTP03_Date_Time_Period', 112
EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, 'DataOut834DMG', 'DMG02_Date_Time_Period', 112


exec sp_br_DebugPoint @intEmployersID, @intJobsID, '834FC: Format Datetime'

					
--Replace the SSN dashes in the NM1 Segment
SET		@varRMDashOF = NULL
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'RemoveDashesFromNM109',  	
							@varRMDashOF OUTPUT

IF	@varRMDashOF IS NOT NULL
	IF	LTRIM(RTRIM(@varRMDashOF)) = '1'
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 15, 'DataOut834NM1', 'NM109_ID_Code', '-', ''


set		@varDB = '834FC: Remove SSN from NM109 = ' + @varRMDashOF
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

					
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'UpdateHD01To024Where349Term',  	
							@varHD01Term OUTPUT

IF	@varHD01Term IS NOT NULL
	IF	LTRIM(RTRIM(@varHD01Term)) = '1'
		BEGIN
		
			exec sp_br_DebugPoint @intEmployersID, @intJobsID, '834FC: UpdateHD01To024Where349Term'
					
			UPDATE	DO
			SET		HD01_Maintenance_Type_Code = '024'
			FROM	DataOut834HD DO
					INNER JOIN DataOut834DTP DODTP
						ON DO.mapJobsID = DODTP.mapJobsID
						AND DO.MapperID = DODTP.MapperID
			WHERE	DO.mapJobsID = @intJobsID
			AND		DO.mapSegmentID = 47
			AND		DO.mapSegmentID = 48
			AND		DODTP.DTP01_Date_Time_Qualifier = '349'
			AND		DODTP.DTP03_Date_Time_Period IS NOT NULL
			AND		DO.HD01_Maintenance_Type_Code = '030'
			
		END		
		
		--EXEC sp_br_Seg_ReplaceField	@intJobsID, 15, 'DataOut834NM1', 'NM109_ID_Code', '-', ''


/**********************
Covert the File to all UPPER case
***********************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'AllUpper',  	
							@varAllUpper OUTPUT

IF	@varAllUpper IS NOT NULL
	IF	LTRIM(RTRIM(@varAllUpper)) = '1'
		EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID,'UPPER'

set		@varDB = '834FC: UPPER = ' + ISNULL(@varAllUpper,'0')
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

--Order the INS17
CREATE TABLE #tmpTwins
	(
	mapJobsID				int,
	PersonsMapperID 		uniqueidentifier,
	DMG02_Date_Time_Period	varchar(75)
	)

INSERT INTO #tmpTwins
SELECT	mapJobsID,
		PersonsMapperID,
		DMG02_Date_Time_Period
FROM	DataOut834DMG
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 19
AND		DependentsMapperID IS NOT NULL
AND		DMG02_Date_Time_Period IS NOT NULL
GROUP BY
		mapJobsID,
		PersonsMapperID,
		DMG02_Date_Time_Period
HAVING COUNT(DMG02_Date_Time_Period) > 1

set		@varDB = '834FC: Insert data into #tmpTwins '
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

DECLARE Csr CURSOR FAST_FORWARD FOR
SELECT 	DO.PersonsMapperID, DO.MapperID
FROM    DataOut834DMG DO
		INNER JOIN #tmpTwins T
			ON DO.mapJobsID = T.mapJobsID
			AND	DO.PersonsMapperID = T.PersonsMapperID
			AND	DO.DMG02_Date_Time_Period = T.DMG02_Date_Time_Period
WHERE   DO.mapJobsID = @intJobsID
AND		DO.mapSegmentID = 19
AND		DO.DependentsMapperID IS NOT NULL
ORDER BY 
		DO.PersonsMapperID, 
		DO.MapperID

DECLARE	@uPersonsMapperID uniqueidentifier, 
		@uMapperID uniqueidentifier

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @uPersonsMapperID, @uMapperID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	
    	IF	@uTempMapperID IS NULL
    		BEGIN
    			SET	@uTempMapperID = @uPersonsMapperID
    			SET	@intCount = 0
    		END
  		IF	@uTempMapperID = @uPersonsMapperID
  			SET	@intCount = @intCount + 1
  		IF	@uTempMapperID != @uPersonsMapperID
    		BEGIN
    			SET	@uTempMapperID = @uPersonsMapperID
    			SET	@intCount = 1
    		END
  			
    	UPDATE	DO
    	SET		INS17_Number = @intCount
    	FROM	DataOut834INS DO
    	WHERE	mapJobsID = @intJobsID
    	AND		mapSegmentID = 9
    	AND		MapperID = @uMapperID

    END
    FETCH NEXT FROM Csr INTO @uPersonsMapperID, @uMapperID
    
END
CLOSE Csr
DEALLOCATE Csr

set	@varDB = '834FC: Order INS17 Cursor Completed'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


--Update INS for Surviving Spouse
/*
UPDATE	DO
SET		INS04_Maintain_Reason_Code = '11',
		INS05_Benefit_Status_Code = 'S'
FROM	DataOut834INS DO
		INNER JOIN DataOut834INS DOEM 
			ON DO.PersonsMapperID = DOEM.MapperID
			AND	DO.mapSegmentID = DOEM.mapSegmentID
		INNER JOIN DataOutBAFFDependentCoverage DC 
			ON DO.MapperID = DC.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.mapSegmentID = 9
AND		DO.INS01_Yes_No_Cond_Resp_Code = 'N'
AND		DOEM.INS01_Yes_No_Cond_Resp_Code = 'Y'
AND		DC.CoverageEndDate IS NULL	--Active Dependent Coverage
AND		DOEM.INS12_Date_Time_Period IS NOT NULL	--The Employee is Dead
*/

--Remove the D8 in the INS if there is no Death Date
UPDATE	DO
SET		INS11_Date_Time_Format_Qual = NULL
FROM	DataOut834INS DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 9
AND		INS12_Date_Time_Period IS NULL

set	@varDB = '834FC: Remove the D8 in the INS if there is no Death Date'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

--Get rid of NM108 where NM109 is null (SSN)
UPDATE	DO
SET		NM108_ID_Code_Qualifier = NULL
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 15
AND		NM109_ID_Code IS NULL

set	@varDB = '834FC: Remove NM108 where NM109 is null (SSN)'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

--Don't send PCP if there is none
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 53
AND		NM109_ID_Code IS NULL

set	@varDB = '834FC: Dont send PCP if there is none'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

--Check if field length for NM109 is less than minimum field requirement.  If so, pad with zeros. 
UPDATE	DO
SET NM109_ID_Code = 
	CASE LEN(NM109_ID_Code)
		WHEN 0 THEN '00'
		WHEN 1 THEN '0' + NM109_ID_Code
	END
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 53
AND		LEN(NM109_ID_Code) < 2


set	@varDB = '834FC: Check if field length for NM109 is less than minimum field requirement.  If so, pad with zeros.'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834LX DO
		INNER JOIN DataOut834NM1 DO1
			ON DO.mapJobsID = DO1.mapJobsID
			AND	DO.MapperID = DO1.MapperID
			AND DO.LoopRepeatCount = DO1.LoopRepeatCount
WHERE	DO.mapJobsID = @intJobsID
AND		DO.mapSegmentID = 52
AND		DO1.mapSegmentID = 53
AND		DO1.IncludeInFile = 99


set	@varDB = '834FC: Update LX to 99 for all NM1 loops not sent.'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


--Fix Loop 2000 DTP Segments
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID IN (14,48)
AND		DTP01_Date_Time_Qualifier IN ('337','357')
AND		DTP03_Date_Time_Period IS NULL


set	@varDB = '834FC: Fix Loop 2000 DTP Segments.'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


--Update the QQ items or the MemberID IS NULL
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834REF DO
WHERE	mapJobsID = @intJobsID
AND		(
			(
				mapSegmentID = 13
			AND	(
					REF02_Reference_Ident IS NULL
				OR	REF02_Reference_Ident = '0'
				)
			)
		OR
			(
				mapSegmentID = 12
			AND	REF02_Reference_Ident IS NULL
			)
		)

set	@varDB = '834FC: Update the QQ items or the MemberID IS NULL'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


-- Blank Out invalid phone # by checking length
UPDATE	DO
SET		DO.[PER03_Comm_Number_Qual] 	= NULL,
		DO.[PER04_Comm_Number] 			= NULL
FROM	DataOut834PER DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(DO.[PER04_Comm_Number]) <12
	
set	@varDB = '834FC: Blank Out invalid phone # by checking length - PER03,04'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	
UPDATE	DO
SET		DO.[PER05_Comm_Number_Qual] 	= NULL,
		DO.[PER06_Comm_Number] 			= NULL
FROM	DataOut834PER DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(DO.[PER04_Comm_Number]) <12
	
set	@varDB = '834FC: Blank Out invalid phone # by checking length - PER05,06'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


UPDATE	DO
SET		DO.[PER07_Comm_Number_Qual] 	= NULL,
		DO.[PER08_Comm_Number] 			= NULL
FROM	DataOut834PER DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		LEN(DO.[PER04_Comm_Number]) <12

	
set	@varDB = '834FC: Blank Out invalid phone # by checking length - PER07,08'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB



--Update Communication Numbers
UPDATE	DO
SET		PER07_Comm_Number_Qual = NULL,
		PER08_Comm_Number = NULL
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER08_Comm_Number IS NULL
	
set	@varDB = '834FC: Update Communication Numbers'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


	--This will move FX to WP position
UPDATE	DO
SET		PER05_Comm_Number_Qual = PER07_Comm_Number_Qual,
		PER06_Comm_Number = PER08_Comm_Number,
		PER07_Comm_Number_Qual = NULL,
		PER08_Comm_Number = NULL
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER06_Comm_Number IS NULL

	
set	@varDB = '834FC: move FX to WP position'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


	--This will move WP to the HP position
UPDATE	DO
SET		PER03_Comm_Number_Qual = PER05_Comm_Number_Qual,
		PER04_Comm_Number = PER06_Comm_Number,
		PER05_Comm_Number_Qual = PER07_Comm_Number_Qual,
		PER06_Comm_Number = PER08_Comm_Number,
		PER07_Comm_Number_Qual = NULL,
		PER08_Comm_Number = NULL
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER04_Comm_Number IS NULL
	
set	@varDB = '834FC: move WP to the HP position'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


	--Don't include in file if there were no Numbers
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER04_Comm_Number IS NULL
	
set	@varDB = '834FC: Dont include in file PER record if no numbers stored'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


--Finalize the Phone Number information
EXEC sp_br_Seg_ReplaceField	@intJobsID, 16, 'DataOut834PER', 'PER04_Comm_Number', '-', ''
EXEC sp_br_Seg_ReplaceField	@intJobsID, 16, 'DataOut834PER', 'PER06_Comm_Number', '-', ''
EXEC sp_br_Seg_ReplaceField	@intJobsID, 16, 'DataOut834PER', 'PER08_Comm_Number', '-', ''


set	@varDB = '834FC: Finalize the Phone Number information'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


	--This will move HP back one position if there is a Phone Extension
UPDATE	DO
SET		PER04_Comm_Number = LEFT(PER04_Comm_Number,10),
		PER05_Comm_Number_Qual = 'EX',
		PER06_Comm_Number = RIGHT(PER04_Comm_Number,LEN(PER04_Comm_Number)-10),
		PER07_Comm_Number_Qual = PER05_Comm_Number_Qual,
		PER08_Comm_Number = PER06_Comm_Number
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		LEN(PER04_Comm_Number) > 10
AND		PER04_Comm_Number IS NOT NULL
AND  PER03_Comm_Number_Qual != 'EM'   -- line added njohnson 4/12/04

set	@varDB = '834FC: move HP back one position if there is a Phone Extension'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


	--This will move WP back one position if there is a Phone Extension
UPDATE	DO
SET		PER06_Comm_Number = LEFT(PER06_Comm_Number,10),
		PER07_Comm_Number_Qual = 'EX',
		PER08_Comm_Number = RIGHT(PER06_Comm_Number,LEN(PER06_Comm_Number)-10)
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		LEN(PER06_Comm_Number) > 10
AND		PER06_Comm_Number IS NOT NULL
AND  PER05_Comm_Number_Qual != 'EM'   -- line added njohnson 4/12/04

set	@varDB = '834FC: move WP back one position if there is a Phone Extension PER06, 07, 08'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


	--This will move WP back one position if there is a Phone Extension
UPDATE	DO
SET		PER08_Comm_Number = LEFT(PER08_Comm_Number,10)
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		LEN(PER08_Comm_Number) > 10
AND		PER08_Comm_Number IS NOT NULL
AND  PER07_Comm_Number_Qual != 'EM'   -- line added njohnson 4/12/04


set	@varDB = '834FC: move WP back one position if there is a Phone Extension PER08'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


DECLARE
    @intTablesID		int, 
    @varTableName		varchar(255),
	@varFieldName		varchar(255), 
	@intFieldOrder		int,
	@intLength			int, 
	@intMinLength		int, 
	@intRequiredID		int,
	@intFieldTypeID		int, 
	@intDataElementID	int

/***** Convert the Dates ********/
DECLARE CsrSegments CURSOR FAST_FORWARD FOR
SELECT	DISTINCT 
		T.mapTablesID, 
		TableName, 
		FieldName, 
		FieldOrder, 
		Length, 
		MinLength, 
		mapRequiredID,
		mapFieldTypeID, 
		mapDataElementID
FROM	mapJobsSegment JS
		INNER JOIN mapSegment S 
					ON JS.mapSegmentID = S.mapSegmentID
		INNER JOIN mapTables T 
					ON S.mapTablesID = T.mapTablesID
		INNER JOIN mapFieldFormats FF 
					ON T.mapTablesID = FF.mapTablesID
WHERE	JS.mapJobsID = @intJobsID
AND		mapFieldTypeID IS NOT NULL
AND		mapFieldTypeID in (4,5)
ORDER BY T.mapTablesID, FieldOrder

SET NOCOUNT ON
OPEN CsrSegments
FETCH NEXT FROM CsrSegments INTO @intTablesID, @varTableName, @varFieldName, @intFieldOrder, @intLength, 
									@intMinLength, @intRequiredID, @intFieldTypeID, @intDataElementID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	
    	IF	@intFieldTypeID = 5	--This is a Date
    		BEGIN
    		
    		IF @intDataElementID = 373
			    EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, @varTableName, @varFieldName, 112	--8 digit date
			IF	@intDataElementID = 10008
			    EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, @varTableName, @varFieldName, 12	--6 digit date
			 
			END
		
		IF	@intFieldTypeID = 4
			BEGIN
			
			IF	@intDataElementID = 1251
			    EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, @varTableName, @varFieldName, 112	--8 digit date
			   
			END

		    	

    END
    FETCH NEXT FROM CsrSegments INTO @intTablesID, @varTableName, @varFieldName, @intFieldOrder, @intLength, 
    									@intMinLength, @intRequiredID, @intFieldTypeID, @intDataElementID
    
END
CLOSE CsrSegments
DEALLOCATE CsrSegments

set	@varDB = '834FC: Convert all the Dates Cursor completed.'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


----------------------------------------------------------

/* 
	Only send INS09 (Student Status Code) for Products
	that have Student Age rules.  Ties back to the camOptions table, 
	and since we don't know the actual ProductID or OptionID we use the 
	From and Where Clause that Dynamic Mapping uses.  DM, by default sets this 
	segment to the Student Status, so all we do here is null out the records
	for whom the rule does not apply.
*/

DECLARE @sql varchar(8000)
DECLARE @FromClause varchar(5000)
DECLARE @WhereClause varchar(5000)

-- Get the FROM and WHERE Clauses for this Job (returns Default if not overridden)
SELECT TOP 1 @FromClause = C_FROM.FromWhereClause, @WhereClause = C_WHERE.FromWhereClause
FROM mapDMTableClause TC
INNER JOIN mapDMClause C_FROM ON TC.mapDMFromClauseID = C_FROM.mapDMClauseID
INNER JOIN mapDMClause C_WHERE ON TC.mapDMWhereClauseID = C_WHERE.mapDMClauseID
WHERE TC.mapDMTableID = 2
AND TC.mapJobsID in (-1, @intJobsID)
ORDER BY TC.mapJobsID DESC

set	@varDB = '834FC: Get the FROM and WHERE Clauses for this Job (returns Default if not overridden).'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


-- Build The SQL String
set @sql = '
CREATE TABLE #tmp
	(
	PersonsMapperID  uniqueidentifier,
	DependentsMapperID 		uniqueidentifier,
	Age	int
	)


insert into #tmp
select PersonsMapperID, DependentsMapperID, dbo.CalcAge (Cast(BAFFDE.DateOfBirth as datetime), getdate())
 from DataOutSingleBAFFDependents  BAFFDE
where dbo.CalcAge (Cast(BAFFDE.DateOfBirth as datetime), getdate()) is not null

Update DO Set DO.INS09_Student_Status_Code=null '
	 + ' 

		@FromClause '
	+ '
INNER JOIN #tmp t 										ON 	t.DependentsMapperID		=	BAFFDE.DependentsMapperID

INNER JOIN (
	SELECT  P.EmployersID, ''ProductsBAFFCode''=P.EmployerKey, 
		''OptionsBAFFCode''=O.EmployerKey, O.StudentAge, O.NonStudentAge
	FROM camProducts P 
	INNER JOIN camOptions O ON P.EmployersID = O.EmployersID AND P.ProductsID = O.ProductsID
	) Age 
ON  BAFFEM.mapEmployersID = Age.EmployersID 
AND BAFFEC.ProductsID = Age.ProductsBAFFCode
AND BAFFEC.OptionsID = Age.OptionsBAFFCode

INNER JOIN DataOut834INS DO
	ON  DO.DependentsMapperID = BAFFDE.MapperID 
	AND DO.mapJobsID = @intJobsID 

'

 + ' @WhereClause '
 + '

 
	AND	(	t.Age 	>= 	Age.StudentAge
		OR 	t.Age 	< 	Age.NonStudentAge  
		OR	BAFFDE.DependentRelationID IN (2, 43, 44) ) 
		
		drop table #tmp
		'  -- set to null for all spouses regardless of age.
	
set	@varDB = '834FC: Built SQL: ' + @sql
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


/***************************************************************************************

	Richard W Collins		06/06/2005		TD #4133
	
 	Removed from above since DATEDIFF for years only would not work in some cases
	
 AND 	((DATEDIFF(YY,BAFFDE.DateOfBirth,GETDATE()) >= Age.StudentAge
		OR DATEDIFF(YY,BAFFDE.DateOfBirth,GETDATE()) < Age.NonStudentAge)
		

		
		
		
***************************************************************************************/

	
	
	
-- Replace the Place-holders in the SQL string
set @sql = REPLACE(@sql, '@FromClause', @FromClause)
set @sql = REPLACE(@sql, '@WhereClause', @WhereClause)
set @sql = REPLACE(@sql, '@intJobsID', @intJobsID)
	
set	@varDB = '834FC: Replace the Place-holders in the SQL string @sql.'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB



EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varWhereClause1', @varWhereClause1 OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varWhereClause2', @varWhereClause2 OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varFromClause1', @varFromClause1 OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varFromClause2', @varFromClause2 OUTPUT
	
set	@varDB = '834FC: @varWhereClause1, @varWhereClause2,@varFromClause1, @varFromClause2 .'
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


set @sql = REPLACE(@sql, '@varWhereClause1', ISNULL(@varWhereClause1, ''))
set @sql = REPLACE(@sql, '@varWhereClause2', ISNULL(@varWhereClause2, ''))
set @sql = REPLACE(@sql, '@varFromClause1', ISNULL(@varFromClause1, ''))
set @sql = REPLACE(@sql, '@varFromClause2', ISNULL(@varFromClause2, ''))

set	@varDB = '834FC: START - SQL to Execute:' + @sql
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

IF (@intPrintStudentStatusSQL = 1)
	PRINT (@sql)
	
EXEC(@sql)

set	@varDB = '834FC: Finished Executing :' + @sql
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


----------------------------------------------------------

--  Mark Records as DO NOT SEND For PER, N3, and N4 if the Dependent's
--  Address is the same as the Subscriber.
--  (This can be overridden by a registry key of 'AlwaysSendDepAddress'=1.)

DECLARE @SendDepAddress int
EXEC	sp_mapGetDBRegValue @intEmployersID, 
				@intJobsID, 
				'AlwaysSendDepAddress',  	
				@SendDepAddress OUTPUT
				
					
set	@varDB = '834FC: AlwaysSendDepAddress = ' + Cast(ISNULL(@SendDepAddress,0) as varchar)
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


IF IsNull(@SendDepAddress, 0) <> 1
BEGIN
-- PER
	UPDATE PER
	SET IncludeInFile = 199
	FROM DataOutSingleBAFFDependents BAFFDE 
	JOIN dataout834PER PER ON PER.MapperID = BAFFDE.MapperID
				AND PER.mapJobsID = BAFFDE.mapJobsID
	WHERE BAFFDE.mapJobsID = @intJobsID
	AND BAFFDE.SameAddressAsEmployee = 1
	
	set	@varDB = '834FC: UPDATE PER SET IncludeInFile = 199	FROM DataOutSingleBAFFDependents BAFFDE'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB
	
-- N3
	UPDATE N3
	SET IncludeInFile = 199
	FROM DataOutSingleBAFFDependents BAFFDE 
	JOIN dataout834N3 N3 ON N3.MapperID = BAFFDE.MapperID
				AND N3.mapJobsID = BAFFDE.mapJobsID
	WHERE BAFFDE.mapJobsID = @intJobsID
	AND BAFFDE.SameAddressAsEmployee = 1
		
	set	@varDB = '834FC: UPDATE N3 SET IncludeInFile = 199	FROM DataOutSingleBAFFDependents BAFFDE'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB
	
-- N4
	UPDATE N4
	SET IncludeInFile = 199
	FROM DataOutSingleBAFFDependents BAFFDE 
	JOIN dataout834N4 N4 on N4.MapperID = BAFFDE.MapperID
				and N4.mapJobsID = BAFFDE.mapJobsID
	WHERE BAFFDE.mapJobsID = @intJobsID
	AND BAFFDE.SameAddressAsEmployee = 1
	
	set	@varDB = '834FC: UPDATE N4 SET IncludeInFile = 199	FROM DataOutSingleBAFFDependents BAFFDE'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB
	
/*

 Richard W Collins  -  7/8/2004
 Show PER Record where theres a difference in the dependents Home Phone, Work Phone
 or email addresses

*/

set	@varDB = '834FC: START - Show PER Record where theres a difference in the dependents Home Phone, Work Phone or email addresses '
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

Update DataOut834PER
Set IncludeInFile = 1
From
  DataOut834PER DOP
  Inner Join   
    DataOutSingleBAFFEmployees E on DOP.SubscriberMapperID = E.MapperID
  Inner Join  
    DataOutSingleBAFFDependents D on DOP.DependentsMapperID = D.MapperID
Where 
(
-- Home Phone
 ( IsNull(E.HomePhone,'') <> IsNull(D.HomePhone, E.HomePhone)
   AND D.SameAddressAsEmployee = 1
   AND
   (DOP.PER03_Comm_Number_Qual = 'HP' Or
    DOP.PER05_Comm_Number_Qual = 'HP' Or
    DOP.PER07_Comm_Number_Qual = 'HP')
 ) 
-- Work Phone
  Or
 ( IsNull(E.WorkPhone,'') <> IsNull(D.WorkPhone, E.WorkPhone)
   AND D.SameAddressAsEmployee = 1
   AND
   (DOP.PER03_Comm_Number_Qual = 'WP' Or
    DOP.PER05_Comm_Number_Qual = 'WP' Or
    DOP.PER07_Comm_Number_Qual = 'WP')
 )  

-- Email address
  Or
 ( IsNull(E.Email,'') <> IsNull(D.EMail, E.EMail)
   AND D.SameAddressAsEmployee = 1
   And
   (DOP.PER03_Comm_Number_Qual = 'EM' Or
    DOP.PER05_Comm_Number_Qual = 'EM' Or
    DOP.PER07_Comm_Number_Qual = 'EM')
 )  


)
And DOP.IncludeInFile = 199
And DOP.IsSubscriber <> 1
And DOP.mapJobsID = @intJobsID

	
	set	@varDB = '834FC: Show PER Record where theres a difference in the dependents Home Phone, Work Phone or email addresses'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB
	

/*

 End Richard W Collins Mod  -  7/8/2004

*/
   
 
END


/*

	Richard W Collins		8/23/2004
	Update INS02 element to 18 for all subscribers having INS02 <> 18
	TD #1211

*/


UPDATE 	DataOut834INS
SET	INS02_Individual_Relat_Code = '18'
WHERE	INS02_Individual_Relat_Code <> '18'
AND	INS01_Yes_No_Cond_Resp_Code = 'Y'
AND	mapJobsID = @intJobsID

	
	set	@varDB = '834FC: INS02 element to 18 for all subscribers having INS02 <> 18'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB
	
/*

 	End Richard W Collins Mod	08/23/2004

*/

----------------------------------------------------------

/* njohnson on 5/21/2004
	Added logic to set DTP 303, 348, or 349 to the greater of the existing date
	and the date in the registry key, if the key exists.  NOTE: does not filter 
	on mapSegmentID, so it will update every record where 
	(Used by keys DTP303MinDate, DTP348MinDate, and DTP349MinDate)

*/
DECLARE @DTPMinDate VARCHAR(20)

-- DTP*348
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP348MinDate', @DTPMinDate OUTPUT

	set	@varDB = '834FC: DTP348MinDate = ' + @DTPMinDate
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '348'
	
	set	@varDB = '834FC: DTP03_Date_Time_Period = CONVERT(VARCHAR,  (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))),  112)'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

END


-- DTP*349
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP349MinDate', @DTPMinDate OUTPUT

set	@varDB = '834FC: DTP349MinDate = ' + @DTPMinDate
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '349'
	
	set	@varDB = '834FC: DTP03_Date_Time_Period = CONVERT(VARCHAR,  (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))),  112)'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

END

-- DTP*303
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP303MinDate', @DTPMinDate OUTPUT

set	@varDB = '834FC: DTP303MinDate = ' + @DTPMinDate
exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '303'
	
	set	@varDB = '834FC: DTP03_Date_Time_Period = CONVERT(VARCHAR,  (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))),  112)'
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	
END
----------------------------------------------------------

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END



/*	

	Richard W Collins	3/11/2005
	Update CountryCode to CA if the State is in Canada
	
*/

UPDATE	DataOut834N4
SET		N404_Country_Code = 'CA'
FROM	DataOut834N4
WHERE	mapJobsID = @intJobsID
AND		N402_State_Or_Prov_Code In
		('AB','BC','MB','NB','NL','NS','NT','NU','ON','PE','QC','SK','YT')
AND		mapDMTableID in (19,20)
		
	set	@varDB = '834FC: Update CountryCode to CA if the State is in Canada ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

		
/*

	Richard W Collins	3/18/2005
	Update ZipCode to remove hyphen, blanks or puntuation
	
*/

-- Remove Spaces
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code',' ',''

-- Remove Hyphens
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','-',''

-- Remove Puntuation
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','!',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','.',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','?',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','*',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','&',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','@',''
		
	set	@varDB = '834FC: Update ZipCode fields to remove hyphen, blanks or puntuation ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	

/*	
	Richard W Collins	4/04/2005
	Trim Country Code to 3 characters per TD #3690
	
*/

UPDATE	DataOut834N4
SET		N404_Country_Code = Left(N404_Country_Code,3)
FROM	DataOut834N4
WHERE	mapJobsID = @intJobsID
	
		
	set	@varDB = '834FC: Trim Country Code to 3 characters per TD #3690 ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	
/*	
	Richard W Collins	7/05/2005
	TD #3982
	
*/

-- Blank State if Country Code is not CAN, USA or BLANK

UPDATE	DO
SET		N402_State_Or_Prov_Code = NULL
FROM	DataOut834N4 DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[N404_Country_Code],'USA') Not In ('US','USA','U.S','CAN','CA')
		
	set	@varDB = '834FC: Blank State if Country Code is not CAN, USA or BLANK ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	
-- Blank Email if invalid

UPDATE 	DO
SET 	DO.[PER04_Comm_Number] = NULL
FROM	DataOut834PER DO
WHERE 	[mapJobsID]	=	@intJobsID
AND		DO.[PER03_Comm_Number_Qual] = 'EM'
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER04_Comm_Number]))) = 0 											
		AND 	LEFT(LTRIM(DO.[PER04_Comm_Number]), 1) <> '@'  													
		AND 	RIGHT(RTRIM(DO.[PER04_Comm_Number]), 1) <> '.' 														
		AND 	CHARINDEX('.',DO.[PER04_Comm_Number],CHARINDEX('@', DO.[PER04_Comm_Number])) - CHARINDEX('@', DO.[PER04_Comm_Number]) > 1 		
		AND 	LEN(LTRIM(RTRIM(DO.[PER04_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER04_Comm_Number])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER04_Comm_Number])))) >= 3 									
		AND 	(CHARINDEX('.@', DO.[PER04_Comm_Number]) = 0 AND CHARINDEX('..', DO.[PER04_Comm_Number]) = 0) 					
		)
AND		ISNULL(DO.[PER04_Comm_Number],'') != ''


		
	set	@varDB = '834FC: Blank Blank Email if invalid  PER04_Comm_Number' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	
UPDATE 	DO
SET 	DO.[PER06_Comm_Number] = NULL
FROM	DataOut834PER DO
WHERE 	[mapJobsID]	=	@intJobsID
AND		DO.[PER05_Comm_Number_Qual] = 'EM'
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER06_Comm_Number]))) = 0 											
		AND 	LEFT(LTRIM(DO.[PER06_Comm_Number]), 1) <> '@'  														
		AND 	RIGHT(RTRIM(DO.[PER06_Comm_Number]), 1) <> '.' 														
		AND 	CHARINDEX('.',DO.[PER06_Comm_Number],CHARINDEX('@', DO.[PER06_Comm_Number])) - CHARINDEX('@', DO.[PER06_Comm_Number]) > 1 		
		AND 	LEN(LTRIM(RTRIM(DO.[PER06_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER06_Comm_Number])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER06_Comm_Number])))) >= 3 									
		AND 	(CHARINDEX('.@', DO.[PER06_Comm_Number]) = 0 AND CHARINDEX('..', DO.[PER06_Comm_Number]) = 0) 					
		)
AND		ISNULL(DO.[PER06_Comm_Number],'') != ''
		
	set	@varDB = '834FC: Blank Blank Email if invalid  PER06_Comm_Number' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

	
UPDATE 	DO
SET 	DO.[PER08_Comm_Number] = NULL
FROM	DataOut834PER DO
WHERE 	[mapJobsID]	=	@intJobsID
AND		DO.[PER07_Comm_Number_Qual] = 'EM'
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER08_Comm_Number]))) = 0 											
		AND 	LEFT(LTRIM(DO.[PER08_Comm_Number]), 1) <> '@'  														
		AND 	RIGHT(RTRIM(DO.[PER08_Comm_Number]), 1) <> '.' 														
		AND 	CHARINDEX('.',DO.[PER08_Comm_Number],CHARINDEX('@', DO.[PER08_Comm_Number])) - CHARINDEX('@', DO.[PER08_Comm_Number]) > 1 		
		AND 	LEN(LTRIM(RTRIM(DO.[PER08_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER08_Comm_Number])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER08_Comm_Number])))) >= 3 									
		AND 	(CHARINDEX('.@', DO.[PER08_Comm_Number]) = 0 AND CHARINDEX('..', DO.[PER08_Comm_Number]) = 0) 					
		)
AND		ISNULL(DO.[PER08_Comm_Number],'') != ''
		
		
	set	@varDB = '834FC: Blank Blank Email if invalid  PER08_Comm_Number' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

		
-- Postal code should be no longer than 9 characters 

UPDATE	DO
SET		DO.[N403_Postal_Code] = Left(DO.[N403_Postal_Code],9)
FROM	DataOut834N4 DO
WHERE	DO.[mapJobsID] = @intJobsID		

		
	set	@varDB = '834FC: Postal code should be no longer than 9 characters ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB


-- INS08 should be NULL when INS01 != 'Y'
/*
UPDATE	DO
SET		DO.[INS08_Employment_Status_Code] = NULL
FROM	DataOut834INS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[INS01_Yes_No_Cond_Resp_Code],'') != 'Y'
*/

-- HD05 should be NULL when INS01 != 'Y'

UPDATE	HD
SET		HD.[HD05_Coverage_Level_Code] = NULL
FROM	DataOut834HD	HD
JOIN	DataOut834INS	INS 	On	INS.[mapJobsID] = 	HD.[mapJobsID]
								And	INS.[MapperID]	=	HD.[MapperID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		ISNULL(INS.[INS01_Yes_No_Cond_Resp_Code],'') != 'Y'

		
	set	@varDB = '834FC: Set HD05 = NULL when INS01 != Y ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB

		
	set	@varDB = '834FC: COMPLETED! ' 
	exec sp_br_DebugPoint @intEmployersID, @intJobsID, @varDB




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
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
