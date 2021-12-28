SET NOCOUNT ON

DECLARE @varSourceZipField as varchar(200)
DECLARE @varDestOptionsID as varchar(25)
DECLARE @intNextYear as int
DECLARE @intHomeWorkFlag as int
DECLARE @intAuditLogonID as int
DECLARE @intEmployersID as int
DECLARE @varTDTable as varchar(25)
DECLARE @intDebug as int
DECLARE @bitDeleteZipCodesOptions as int

if exists (select * from sysobjects where id = object_id(N'[dbo].[#t]') and OBJECTPROPERTY(id, N'IsTable') = 1)
drop table [dbo].[#t]


SET @intDebug 			= 0 			-- 1 to see prints instead of execution, 0 to execute
SET @intEmployersID 		= 74  			--Campus EmployersID
SET @intNextYear 		= 1    			--ENTER 1 for NextYear and 0 for Current Year
SET @bitDeleteZipCodesOptions 	= 1 			-- enter 1 to delete all current ZipCodes for a given option, otherwise 0
SET @intAuditLogonID 		= -12 			--INSERT AUDIT LOGON ID
SET @varTDTable 		= 'TD7195' 		-- Name of DTS Table
SET @varSourceZipField 		= 'Zip' 		-- Field name for ZipCode in DTS Table
SET @varDestOptionsID 		= '6025' 		-- OptionsID
SET @intHomeWorkFlag 		= 0			-- Value loaded to the HomeWorkFlag Field

/*

SELECT * FROM EMPLOYERS WHERE EMPLOYERSID = 74

*/


DECLARE @varDate as varchar(25)
DECLARE @varZipTable as varchar(50)
DECLARE @varZipOptionTable as varchar(50)
DECLARE @varSource as varchar(2000)
DECLARE @varDest as varchar(2000)
DECLARE @varSQL as varchar(8000)


SET @varSource = '[CAEDBSA40\LOB1].[Campus].[UP\cma04].[' + @varTDTable + ']'
SET @varDest = '[CAEDBSA40\LOB1].[Campus].[UP\cma04].[DCZipCodes]'

IF(@intDebug = 1)
	PRINT @varSource
	


SELECT @varDate = Convert(varchar,Getdate(),101)

IF(@intNextYear = 0)
	BEGIN
		SET @varZipTable = 'EmployersZipCodes'
		SET @varZipOptionTable = 'EmployersZipCodesOptions'
	END
ELSE
	BEGIN
		SET @varZipTable = 'NextYearEmployersZipCodes'
		SET @varZipOptionTable = 'NextYearEmpZipCodesOpts'
	END


IF(@bitDeleteZipCodesOptions = 1)
BEGIN
	SET @varSQL = 'DELETE FROM ' + @varZipOptionTable + ' WHERE EmployersID = ' + Cast(@intEmployersID as varchar) + ' AND OptionsID = ' + @varDestOptionsID

	IF(@intDebug = 1)
		PRINT (@varSQL)
	ELSE
		EXEC (@varSQL)
END


SET @varSQL  = 'Delete from ' + @varDest 

EXEC (@varSQL)


SET @varSQL = 'Insert Into ' + @varDest + ' (ZipCode, OptionsID) Select ' + @varSourceZipField + ' as ZipCode, ' + @varDestOptionsID + ' as OptionsID From ' + @varSource 

EXEC (@varSQL)



DECLARE @intTotal as int
DECLARE @intCur as int
DECLARE @intZip as int
DECLARE @varZip as varchar(25)
DECLARE @intOptionsID as int
DECLARE @intZCCount as int
DECLARE @intZCOCount as int

CREATE TABLE #t
(
	RecordID int Identity (1,1),
	ZipCode  varchar(25),
	Zip  int
)

INSERT INTO #t (ZipCode) SELECT ZipCode FROM [CAEDBSA40\LOB1].[Campus].[UP\cma04].[DCZipCodes] 

UPDATE 	t
SET 	Zip = Cast(ZipCode as int)
FROM 	#t t

SELECT @intTotal = Count(*)  FROM #t

SET @intCur = 0
SET @intZCCount = 0
SET @intZCOCount = 0

SELECT @intOptionsID = Cast(@varDestOptionsID as int)

WHILE (@intCur < @intTotal)
BEGIN

	
	SET @intCur = @intCur + 1
	
	SELECT 
		@varZip = ZipCode,
		@intZip = Zip
	FROM	#t t
	WHERE t.RecordID = @intCur

	IF(@intNextYear = 0)
	BEGIN
		IF NOT EXISTS(SELECT * FROM EmployersZipCodes WHERE EmployersZipCodes = @intZip And EmployersID = @intEmployersID)
		BEGIN
			SET @varSQL = '
INSERT INTO EmployersZipCodes (EmployersID, EmployersZipCodes, EmployerKey, AuditLogonID)
SELECT ' + Cast(@intEmployersID as varchar) + ', ' + Cast(@intZip as varchar) + ', ''' + @varZip + ''', ' + Cast(@intAuditLogonID as varchar)
	
			SET @intZCCount = @intZCCount + 1
			IF(@intDebug = 1)
				PRINT (@varSQL)
			ELSE
				EXEC (@varSQL)
		END
	
		
		IF NOT EXISTS(SELECT * FROM EmployersZipCodesOptions WHERE EmployersZipCodes = @intZip AND OptionsID = @intOptionsID And EmployersID = @intEmployersID)
		BEGIN
			SET @varSQL = '
INSERT INTO EmployersZipCodesOptions (EmployersID, EmployersZipCodes, OptionsID, HomeWorkFlag, EmployerKey, AuditLogonID)
SELECT ' + Cast(@intEmployersID as varchar) + ', ' + Cast(@intZip as varchar) + ', ' + @varDestOptionsID + ', ' + Cast(@intHomeWorkFlag as varchar) + ', NULL as EmployerKey, ' + Cast(@intAuditLogonID as varchar)
		
			SET @intZCOCount = @intZCOCount + 1
			IF(@intDebug = 1)
				PRINT (@varSQL)
			ELSE
				EXEC (@varSQL)
		END
	END
	ELSE
	BEGIN
		IF NOT EXISTS(SELECT * FROM NextYearEmployersZipCodes WHERE EmployersZipCodes = @intZip And EmployersID = @intEmployersID)
		BEGIN
			SET @varSQL = '
INSERT INTO NextYearEmployersZipCodes (EmployersID, EmployersZipCodes, EmployerKey, AuditLogonID)
SELECT ' + Cast(@intEmployersID as varchar) + ', ' + Cast(@intZip as varchar) + ', ''' + @varZip + ''', ' + Cast(@intAuditLogonID as varchar)
	
			SET @intZCCount = @intZCCount + 1
			IF(@intDebug = 1)
				PRINT (@varSQL)
			ELSE
				EXEC (@varSQL)
		END
	
	
		
	
		IF NOT EXISTS(SELECT * FROM NextYearEmpZipCodesOpts WHERE EmployersZipCodes = @intZip AND OptionsID = @intOptionsID And EmployersID = @intEmployersID)
		BEGIN
			SET @varSQL = '
INSERT INTO NextYearEmpZipCodesOpts (EmployersID, EmployersZipCodes, OptionsID, HomeWorkFlag, EmployerKey, AuditLogonID)
SELECT ' + Cast(@intEmployersID as varchar) + ', ' + Cast(@intZip as varchar) + ', ' + @varDestOptionsID + ', ' + Cast(@intHomeWorkFlag as varchar) + ', NULL as EmployerKey, ' + Cast(@intAuditLogonID as varchar)
				
			SET @intZCOCount = @intZCOCount + 1
			IF(@intDebug = 1)
				PRINT (@varSQL)
			ELSE
				EXEC (@varSQL)
		END
	END	

	
END

DROP TABLE #t

PRINT ''
PRINT '____________________________________________________________'
PRINT ''

SET @varSQL = 'UPDATE Z
SET EmployerKey = ISNULL(REPLICATE(''0'',5-LEN(EmployerKey)),'''') + ISNULL(EmployerKey,'''')
FROM ' + @varZipTable + ' Z
WHERE AuditLogonID = ' + cast(@intAuditLogonID as varchar) + '
AND DataChangeDate > = ''' + @varDate + '''
And EmployersID = ' + Cast(@intEmployersID as varchar) + '
And Len(EmployerKey) < 5'

IF(@intDebug = 1)
	PRINT (@varSQL)
ELSE
	EXEC (@varSQL)

PRINT ''
PRINT '____________________________________________________________'
PRINT ''

PRINT 'Total ZipCodes inserted = ' + Cast(@intZCCount as varchar)
PRINT 'Total ZipCodeOptions inserted = ' + Cast(@intZCOCount as varchar)

SET NOCOUNT OFF