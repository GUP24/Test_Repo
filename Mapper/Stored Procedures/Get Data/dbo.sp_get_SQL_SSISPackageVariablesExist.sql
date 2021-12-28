CREATE PROCEDURE stage.sp_get_SQL_SSISPackageVariablesExist
(
	@varPackageName varchar(255)
)

AS

/******************************************************************
Purpose :	This Proc will return the Sql that is used to query the
			SSIS Server to determine if a package has specific 
			variables defined		
Inputs  :   @varPackageName - SSIS Package Name
Returns :   Sql to execute against SSIS Server
Authors	:	Jeremy Gannaway		08/26/2012
History	:	
Notes	:		
*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

BEGIN TRY

DECLARE @sql varchar(1000) =
'IF (SELECT COUNT(DISTINCT VarName)
	FROM (	SELECT Vars.rowset.value(''declare namespace p1="www.microsoft.com/SqlServer/Dts";./p1:Property[@p1:Name=''''ObjectName''''][1]'',''nvarchar(max)'') AS VarName
			FROM (	SELECT CAST(CAST(P.packagedata AS VARBINARY(MAX)) AS XML) AS PackageData 
					FROM sysssispackages p
						INNER JOIN sysssispackagefolders f
							ON p.folderid = f.folderid
					WHERE f.foldername = ''Campus''
						AND p.name = ''@varPackageName'') x
			CROSS APPLY PackageData.nodes(''declare namespace DTS="www.microsoft.com/SqlServer/Dts";/DTS:Executable/DTS:Variable'') Vars(rowset)) v
	WHERE VarName IN (''mapConnection1'',''mapConnection2'',''mapFileLoadID'',''mapJobID'')) = 4
	SELECT 1
ELSE
	SELECT 0'
	
SELECT REPLACE(@sql, '@varPackageName', @varPackageName)

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
