CREATE PROCEDURE stage.sp_834_ChangeIncludeInFileFlag
								(
								@intEmployersID 			int, 
								@intJobsID 					int,
								@varSourceTableName			varchar(255),
								@tinySourceIncludeInFile	tinyint,
								@intJoinOnAdditionalInfo	int = 0,
								@intPrintSQLOnly			int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/21/2004	Modified
													Added FAST_FORWARD to cursor declaration
													
			Richard W Collins			07/27/2005	Modified
													Added optional parameter to force join on AdditionalInformation
													Added Debug Print Parameter




Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varTargetTableName	varchar(255)
DECLARE	@varSQL				varchar(1000)


/*****************************
Create a cursor and get the tablenames
*****************************/
DECLARE Csr CURSOR FAST_FORWARD FOR






SELECT	Name
FROM    sys.objects
WHERE   Name LIKE 'DataOut834%'
AND		Name != @varSourceTableName

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @varTargetTableName
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
		IF(@intJoinOnAdditionalInfo = 1)
		BEGIN
		SET	@varSQL = 'UPDATE	DOT
						SET		IncludeInFile = ' + CAST(@tinySourceIncludeInFile as varchar) + '
						FROM	' + @varTargetTableName + ' DOT
								INNER JOIN ' + @varSourceTableName + ' DOS
									ON DOT.mapJobsID = DOS.mapJobsID
									AND DOT.MapperID = DOS.MapperID
									AND DOT.AdditionalInformation = DOS.AdditionalInformation
						WHERE	DOT.mapJobsID = ' + CAST(@intJobsID as varchar) + '
						AND		DOS.IncludeInFile = ' + CAST(@tinySourceIncludeInFile as varchar)
		END
		ELSE
		BEGIN
		SET	@varSQL = 'UPDATE	DOT
						SET		IncludeInFile = ' + CAST(@tinySourceIncludeInFile as varchar) + '
						FROM	' + @varTargetTableName + ' DOT
								INNER JOIN ' + @varSourceTableName + ' DOS
									ON DOT.mapJobsID = DOS.mapJobsID
									AND DOT.MapperID = DOS.MapperID
						WHERE	DOT.mapJobsID = ' + CAST(@intJobsID as varchar) + '
						AND		DOS.IncludeInFile = ' + CAST(@tinySourceIncludeInFile as varchar)
		END
		
		IF (@intPrintSQLOnly = 1)
			PRINT (@varSQL)
		ELSE
			EXEC (@varSQL)
		
    END
    FETCH NEXT FROM Csr INTO @varTargetTableName
    
END
CLOSE Csr
DEALLOCATE Csr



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
