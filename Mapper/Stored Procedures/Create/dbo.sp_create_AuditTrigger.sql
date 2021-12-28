CREATE PROC [stage].[sp_create_AuditTrigger]
(
	@varTable varchar(200),
	@varTableHistory varchar(200),
	@varSchema varchar(100) = 'dbo',
	@varAuthor varchar(50) = 'Author',
	@bitPrintSql bit = 0
)

AS
/*
DECLARE @varTable varchar(200) = 'mapJobSSRSReportConfig'
DECLARE @varTableHistory varchar(200) = 'mapJobSSRSReportConfigHistory'
DECLARE @varSchema varchar(100) = 'dbo'
DECLARE @varAuthor varchar(50) = 'Author'
DECLARE @varDate varchar(10) = CONVERT(VARCHAR, GETDATE(), 101)
DECLARE @bitPrintSql bit = 1
*/
DECLARE @varDate varchar(10) = CONVERT(VARCHAR, GETDATE(), 101)

--Error Checking Begin
IF ((	SELECT COLUMN_NAME
		FROM INFORMATION_SCHEMA.COLUMNS
		WHERE TABLE_NAME = @varTable
			AND ORDINAL_POSITION = (SELECT MAX(ORDINAL_POSITION)
									FROM INFORMATION_SCHEMA.COLUMNS
									WHERE TABLE_NAME = @varTable)) <> 'AuditLogonID')
BEGIN
	RAISERROR('The last column in the table must be AuditLogonID!', 16, 1)
	GOTO ERROR
END

IF ((	SELECT COLUMN_NAME
		FROM INFORMATION_SCHEMA.COLUMNS
		WHERE TABLE_NAME = @varTable
			AND ORDINAL_POSITION = (SELECT MAX(ORDINAL_POSITION) - 1
									FROM INFORMATION_SCHEMA.COLUMNS
									WHERE TABLE_NAME = @varTable)) <> 'DataChangeDate')
BEGIN
	RAISERROR('The second to last column in the table must be DataChangeDate!', 16, 1)
	GOTO ERROR
END

IF NOT EXISTS(	SELECT COLUMN_NAME
				FROM INFORMATION_SCHEMA.COLUMNS
				WHERE COLUMNPROPERTY(OBJECT_ID(QUOTENAME(TABLE_SCHEMA) + '.' + QUOTENAME(TABLE_NAME)), COLUMN_NAME, 'IsIdentity') = 1					
					AND TABLE_NAME = @varTable )
BEGIN
	RAISERROR('The table must have an Identity column to use this script!', 16, 1)
	GOTO ERROR
END

IF( (
SELECT COUNT(*) FROM
(
	SELECT ORDINAL_POSITION, COLUMN_NAME, DATA_TYPE
	FROM INFORMATION_SCHEMA.COLUMNS
	WHERE TABLE_NAME = @varTable
	EXCEPT
	SELECT ORDINAL_POSITION, COLUMN_NAME, DATA_TYPE
	FROM INFORMATION_SCHEMA.COLUMNS
	WHERE TABLE_NAME = @varTableHistory
) x ) <> 0 )
BEGIN
	RAISERROR('There is a mismatch between the columns in the table and history table! The tables must match except for the extra column ActionFlag in the history table!', 16, 1)
	GOTO ERROR
END

IF ((SELECT COUNT(*) FROM 
		(
		SELECT ORDINAL_POSITION, COLUMN_NAME, DATA_TYPE
		FROM INFORMATION_SCHEMA.COLUMNS
		WHERE TABLE_NAME = @varTableHistory
		EXCEPT
		SELECT ORDINAL_POSITION, COLUMN_NAME, DATA_TYPE
		FROM INFORMATION_SCHEMA.COLUMNS
		WHERE TABLE_NAME = @varTable
		) x ) > 1 )
BEGIN
	RAISERROR('There is a mismatch between the columns in the table and history table! The tables must match except for the extra column ActionFlag in the history table!', 16, 1)
	GOTO ERROR
END

IF ((	SELECT COLUMN_NAME
		FROM INFORMATION_SCHEMA.COLUMNS
		WHERE TABLE_NAME = @varTableHistory
			AND ORDINAL_POSITION = (SELECT MAX(ORDINAL_POSITION)
									FROM INFORMATION_SCHEMA.COLUMNS
									WHERE TABLE_NAME = @varTableHistory)) <> 'ActionFlag')
BEGIN
	RAISERROR('The last column in the history table must be ActionFlag!', 16, 1)
	GOTO ERROR
END
--Error Checking End

DECLARE @varSqlTrig		varchar(8000)
DECLARE @varDropTrig	varchar(8000)
DECLARE @varIdentity	varchar(200) = ''

SET @varDropTrig = 
'IF  EXISTS (SELECT * FROM sys.triggers WHERE object_id = OBJECT_ID(N''[$schema$].[Trg_$tablename$_Audit]''))
DROP TRIGGER [$schema$].[Trg_$tablename$_Audit]'

SET @varSqlTrig = 
'-- =============================================
-- Author:		$author$
-- Create date: $date$
-- Description:	History Trigger - After INSERT, UPDATE, Delete
-- =============================================
CREATE TRIGGER $schema$.Trg_$tablename$_Audit
   ON  $schema$.$tablename$ 
   AFTER INSERT, UPDATE, DELETE
AS 
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	DECLARE @ActionFlag as char(1);
    SET @ActionFlag = 
		(CASE 
			WHEN EXISTS(SELECT * FROM INSERTED) AND EXISTS(SELECT * FROM DELETED)
				THEN ''U''
			WHEN EXISTS(SELECT * FROM INSERTED)
				THEN ''I''
			WHEN EXISTS(SELECT * FROM DELETED)
				THEN ''D''
		END)	
	
	IF (@ActionFlag IN (''I'',''U''))
	BEGIN	
		SELECT * INTO #ti FROM INSERTED

		UPDATE #ti
		SET DataChangeDate = GETDATE(),
			AuditLogonID = SUSER_SNAME()

		INSERT INTO $schema$.$tablename$History
		SELECT *, @ActionFlag
		FROM #ti
		
		UPDATE $schema$.$tablename$ 
		SET DataChangeDate = t.DataChangeDate,
			AuditLogonID = t.AuditLogonID
		FROM #ti t
		WHERE $schema$.$tablename$.$id$ = t.$id$
		
		DROP TABLE #ti
	END
	ELSE IF (@ActionFlag = ''D'')
	BEGIN
		SELECT * INTO #td FROM DELETED
		
		UPDATE #td
		SET DataChangeDate = GETDATE(),
			AuditLogonID = SUSER_SNAME()	
		
		INSERT	INTO $schema$.$tablename$History
		SELECT	*,
				@ActionFlag
		FROM	#td	
		
		DROP TABLE #td	
	END	
END'

SELECT @varIdentity = COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_SCHEMA = @varSchema 
	AND (COLUMNPROPERTY(object_id(TABLE_NAME), COLUMN_NAME, 'IsIdentity') = 1)
	AND TABLE_NAME = @varTable
ORDER BY ORDINAL_POSITION

SET @varSqlTrig = REPLACE(@varSqlTrig,'$author$', @varAuthor)
SET @varSqlTrig = REPLACE(@varSqlTrig,'$date$', @varDate)
SET @varSqlTrig = REPLACE(@varSqlTrig,'$schema$', @varSchema)
SET @varSqlTrig = REPLACE(@varSqlTrig,'$tablename$', @varTable)
SET @varSqlTrig = REPLACE(@varSqlTrig,'$id$', @varIdentity)

SET @varDropTrig = REPLACE(@varDropTrig,'$schema$', @varSchema)
SET @varDropTrig = REPLACE(@varDropTrig,'$tablename$', @varTable)

BEGIN
	IF (@bitPrintSql = 1)
	BEGIN
		print(@varDropTrig)
		print('GO')
		print(@varSqlTrig)
	END
	ELSE
	BEGIN
		exec(@varDropTrig)
		exec(@varSqlTrig)
	END
END

RETURN
ERROR:
	PRINT 'There was an error processing ' + @varTable
GO

DBA.StageToDBO

GO