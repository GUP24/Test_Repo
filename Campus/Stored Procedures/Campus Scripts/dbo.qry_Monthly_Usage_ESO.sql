/****** Object:  Stored Procedure dbo.qry_Monthly_Usage_ESO    Script Date: 8/4/2005 10:28:55 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[qry_Monthly_Usage_ESO]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[qry_Monthly_Usage_ESO]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure [dbo].[qry_Monthly_Usage_ESO]    Script Date: 8/4/2005 10:28:55 AM ******/



CREATE PROCEDURE [dbo].[qry_Monthly_Usage_ESO]
	(
		@intEmployersID	int,
		@dtStartDate	datetime	=	NULL,
		@dtEndDate		datetime	=	NULL,
		@intPrintOnly	int			=	0
	)

AS


/******************************************************************
Purpose :	Returns beneficiary & coverage records that have been changed in the last month

Inputs  :   
		
Authors	:	Thuy Bui        08/29/2005

History:	Thuy Bui		08/29/2005	Copied from qry_Monthly_Usage_MKI and modified for PERA
										For PERA...please exclude all negative audit logon ids from the extract.  
										All admins that get counted should have a row in the administration table.

Notes:		

exec 	qry_Monthly_Usage_ESO
*******************************************************************/

SET NOCOUNT ON


DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcEmployerKey				varchar(30)
DECLARE	@dtToday					datetime
DECLARE	@dtFirstDayOfThisMonth		datetime
DECLARE	@dtFirstDayOfPreviousMonth	datetime
DECLARE	@dtLastDayOfPreviousMonth	datetime

DECLARE	@cDivider					char(80)

DECLARE	@iAdmin						int
DECLARE	@iSubTot					int

DECLARE	@iAdminTot					int
DECLARE	@iTot						int

DECLARE @SQLString 					NVARCHAR(4000)
DECLARE @vcIncDB 					varchar(20)
DECLARE	@NCount 					int
DECLARE	@paramdef 					nvarchar(1000)

/*
DECLARE	@intEmployersID				int,
		@dtStartDate				datetime,
		@dtEndDate					datetime,
		@intPrintOnly				int
		
SELECT	@intEmployersID				= 	68,
		@dtStartDate				=	'mm/dd/yyyy',
		@dtEndDate					=	'mm/dd/yyyy',
		@intPrintOnly				=	0
*/


SET	@vcEmployerKey = CAST(@intEmployersID AS varchar(30))

SELECT 	@vcIncDB = LTRIM([IncCampusDatabaseName])
FROM	eeDatabaseName

create table #Report
      (
      	Field1		varchar(50),
      	Field2		varchar(50),
      	Field3		varchar(50),
      	Field4		varchar(50),
      	Field5		varchar(50),
      	Field6		varchar(50),
      	FieldOrder	tinyint
      )


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


SET	@iAdmin		=	0
SET	@iSubTot	=	0

SET	@iAdminTot	=	0
SET	@iTot		=	0

IF ISDATE(@dtStartDate) = 0 OR ISDATE(@dtEndDate) = 0
	BEGIN
		SET @dtToday = GETDATE()
		SET	@dtLastDayOfPreviousMonth = DATEADD(d,
												-1,
												CAST(
														CAST(MONTH(@dtToday) AS varchar) +
														'/01/' +
														CAST(YEAR(@dtToday) AS varchar)
														AS datetime
													)
												)

		SET	@dtFirstDayOfPreviousMonth = DATEADD(m,
												-1,
												CAST(
														CAST(MONTH(@dtToday) AS varchar) +
														'/01/' +
														CAST(YEAR(@dtToday) AS varchar)
														AS datetime
													)
												)

		SET	@dtFirstDayOfThisMonth = CAST(
											CAST(MONTH(@dtToday) AS varchar) +
											'/01/' +
											CAST(YEAR(@dtToday) AS varchar)
											AS datetime
											)
	END
ELSE
	BEGIN
		SET @dtToday = GETDATE()
		SET @dtFirstDayOfPreviousMonth	= 	@dtStartDate
		SET @dtLastDayOfPreviousMonth	= 	@dtEndDate
		SET @dtFirstDayOfThisMonth		=	DATEADD(d, 1, @dtEndDate)
	END

	
SET	@cDivider = REPLICATE ( '-' , 50 )


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	E.[Name] + ' Usage Tracking Extract',
		'',
		NULL,
		NULL,
		NULL,
		NULL,
		1
FROM	Employers AS E
WHERE	[EmployerKey] = @vcEmployerKey


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'For Month Ending',
		CONVERT(varchar, @dtLastDayOfPreviousMonth, 101),
		NULL,
		NULL,
		NULL,
		NULL,
		2


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'Creation Date',
		CONVERT(varchar, @dtToday, 101),
		NULL,
		NULL,
		NULL,
		NULL,
		3


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'Creation Time',
		CONVERT(varchar, @dtToday, 108),
		NULL,
		NULL,
		NULL,
		NULL,
		4


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		5


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		6


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'Summary Section',
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		7


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		8


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'CHANGES MADE BY:',
		'Self-Serve',
		'Admin',
		'TOTAL',
		NULL,
		NULL,
		9		


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		10


SET @iSubTot = 
	(
		SELECT	COUNT(BCP.PersonsID)
		FROM	Employers AS E
				INNER JOIN BeneficiaryCoveragePercents		AS	BCP	ON	BCP.[EmployersID]	=	E.[EmployersID]
															AND	BCP.[AuditLogonID]			>	0
															AND	BCP.[DataChangeDate] BETWEEN @dtFirstDayOfPreviousMonth AND @dtFirstDayOfThisMonth
		WHERE	E.[EmployerKey] = @vcEmployerKey
	)


SET @SQLString = N'' + '
	SELECT	@iAdmin = COUNT(*)
	FROM	Employers AS E
			INNER JOIN BeneficiaryCoveragePercents		AS	BCP	ON	BCP.[EmployersID]	=	E.[EmployersID]
																AND	BCP.[AuditLogonID]	>	0
																AND	BCP.[DataChangeDate] BETWEEN ''' + CONVERT(varchar, @dtFirstDayOfPreviousMonth, 101) + ''' AND ''' + CONVERT(varchar, @dtFirstDayOfThisMonth, 101) + '''
			INNER JOIN [Administration] 				AS 	A 	ON 	A.[LogonID] 		=  	BCP.[AuditLogonID]
	WHERE	E.[EmployerKey] = ''' + @vcEmployerKey + '''' + ''

Set @paramdef = N'@iAdmin int OutPut'

IF @intPrintOnly = 1
	PRINT @SQLString
ELSE
	EXEC sp_executesql @SQLString, @paramdef, @iAdmin Output


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'TOTAL NUMBER OF BENEFICIARY CHANGES:',
		CAST(@iSubTot - @iAdmin AS varchar),
		CAST(@iAdmin AS varchar),
		CAST(@iSubTot AS varchar),
		NULL,
		NULL,
		11


SET @iAdminTot 	= 	@iAdminTot 	+ @iAdmin
SET @iTot 		= 	@iTot 		+ @iSubTot


SET @iSubTot = 
	(
		SELECT	COUNT(PC.PersonsID)
		FROM	Employers AS E
				INNER JOIN PersonCoverage		AS	PC	ON	PC.[EmployersID]	=	E.[EmployersID]
														AND	PC.[AuditLogonID]	>	0
														AND	PC.[DataChangeDate] BETWEEN @dtFirstDayOfPreviousMonth AND @dtFirstDayOfThisMonth
		WHERE	E.[EmployerKey] = @vcEmployerKey
	)


SET @SQLString = N'' + '
	SELECT	@iAdmin = COUNT(*)
	FROM	Employers AS E
			INNER JOIN PersonCoverage		AS	PC	ON	PC.[EmployersID]	=	E.[EmployersID]
													AND	PC.[AuditLogonID]	>	0
													AND	PC.[DataChangeDate] BETWEEN ''' + CONVERT(varchar, @dtFirstDayOfPreviousMonth, 101) + ''' AND ''' + CONVERT(varchar, @dtFirstDayOfThisMonth, 101) + '''
			INNER JOIN [Administration] 	AS 	A 	ON 	A.[LogonID] 		=  	PC.[AuditLogonID]
	WHERE	E.[EmployerKey] = ''' + @vcEmployerKey + '''' + ''

Set @paramdef = N'@iAdmin int OutPut'

IF @intPrintOnly = 1
	PRINT @SQLString
ELSE
	EXEC sp_executesql @SQLString, @paramdef, @iAdmin Output


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'TOTAL NUMBER OF COVERAGE CHANGES:',
		CAST(@iSubTot - @iAdmin AS varchar),
		CAST(@iAdmin AS varchar),
		CAST(@iSubTot AS varchar),
		NULL,
		NULL,
		12


SET @iAdminTot 	= @iAdminTot + @iAdmin
SET @iTot 		= @iTot 	+ @iSubTot


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		13


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'TOTAL NUMBER OF CHANGES:',
		CAST(@iTot - @iAdminTot AS varchar),
		CAST(@iAdminTot AS varchar),
		CAST(@iTot AS varchar),
		NULL,
		NULL,
		14


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		15


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		16


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		17


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		18


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'DETAIL SECTION',
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		19


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		20


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	'LOGON ID',
		'ID',
		'CLASS ID',
		'RECORD CHANGED',
		'DATE',
		'TIME',
		21
		
		
INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	@cDivider,
		NULL,
		NULL,
		NULL,
		NULL,
		NULL,
		22


create table #Detail
      (
      	LogonID			varchar(50),
      	ID				varchar(30),
      	ClassID			varchar(30),
      	RecordChanged	varchar(30),
      	DateChanged		datetime,
      	TimeChanged		datetime
      )
      
      
SET @SQLString = N'' + '      
	INSERT	INTO #Detail
			(
			LogonID,
			ID,
			ClassID,
			RecordChanged,
			DateChanged,
			TimeChanged
			)
	SELECT	
			L.[UserName],
			P.[SSN],
			CL.[EmployerKey],
			''BENEFICIARY'',
			BCP.[DataChangeDate],
			BCP.[DataChangeDate]
	FROM	Employers AS E
			INNER JOIN BeneficiaryCoveragePercents		AS	BCP	ON	BCP.[EmployersID]	=	E.[EmployersID]
																AND	BCP.[AuditLogonID]	>	0
																AND	BCP.[DataChangeDate] BETWEEN ''' + CONVERT(varchar, @dtFirstDayOfPreviousMonth, 101) + ''' AND ''' + CONVERT(varchar, @dtFirstDayOfThisMonth, 101) + '''
			INNER JOIN Persons							AS	P	ON	P.[EmployersID]		=	BCP.[EmployersID]
																AND	P.[PersonsID]		=	BCP.[PersonsID]
			INNER JOIN Classes							AS	CL	ON	CL.[EmployersID]	=	P.[EmployersID]
																AND	CL.[eeClassID]		=	P.[eeClassID]
			LEFT JOIN [' + @vcIncDB + '].[DBO].[LOGON] 	AS 	L 	ON 	L.[LogonID] 		=  	BCP.[AuditLogonID]
	WHERE	E.[EmployerKey] = ''' + @vcEmployerKey + '''' + ''


IF @intPrintOnly = 1
	PRINT @SQLString
ELSE
	EXEC sp_executesql @SQLString


SET @SQLString = N'' + '      
	INSERT	INTO #Detail
			(
			LogonID,
			ID,
			ClassID,
			RecordChanged,
			DateChanged,
			TimeChanged
			)
	SELECT	
			L.[UserName],
			P.[SSN],
			CL.[EmployerKey],
			''COVERAGE'',
			PC.[DataChangeDate],
			PC.[DataChangeDate]
	FROM	Employers AS E
			INNER JOIN PersonCoverage					AS	PC	ON	PC.[EmployersID]	=	E.[EmployersID]
																AND	PC.[AuditLogonID]	>	0
																AND	PC.[DataChangeDate] BETWEEN ''' + CONVERT(varchar, @dtFirstDayOfPreviousMonth, 101) + ''' AND ''' + CONVERT(varchar, @dtFirstDayOfThisMonth, 101) + '''
			INNER JOIN Persons							AS	P	ON	P.[EmployersID]		=	PC.[EmployersID]
																AND	P.[PersonsID]		=	PC.[PersonsID]
			INNER JOIN Classes							AS	CL	ON	CL.[EmployersID]	=	P.[EmployersID]
																AND	CL.[eeClassID]		=	P.[eeClassID]
			LEFT JOIN [' + @vcIncDB + '].[DBO].[LOGON] 	AS 	L 	ON 	L.[LogonID] 		=  	PC.[AuditLogonID]
	WHERE	E.[EmployerKey] = ''' + @vcEmployerKey + '''' + ''


IF @intPrintOnly = 1
	PRINT @SQLString
ELSE
	EXEC sp_executesql @SQLString


INSERT	INTO #Report
		(
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6,
		FieldOrder
		)

SELECT	
		[LogonID],
		[ID],
		[ClassID],
		[RecordChanged],
		CONVERT(varchar, [DateChanged], 101),
		CONVERT(varchar, [TimeChanged], 108),
		23
FROM	#Detail
ORDER BY
		[LogonID],
		[RecordChanged]		
		

SELECT	
		Field1,
		Field2,
		Field3,
		Field4,
		Field5,
		Field6
FROM	#Report
ORDER BY
		FieldOrder
		
		
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


DROP TABLE #Detail
DROP TABLE #Report


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	DROP TABLE #Detail
	DROP TABLE #Report
	
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error create table #Report'
			WHEN 2 	THEN 'Error select data from table #Report'
			WHEN 3 	THEN 'Error dropping temp tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER OFF 
GO

SET ANSI_NULLS ON 
GO

