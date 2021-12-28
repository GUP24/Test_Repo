   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Sync_InsertUpdate_mapEmployers]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Sync_InsertUpdate_mapEmployers]
GO



CREATE PROCEDURE dbo.sp_Sync_InsertUpdate_mapEmployers
								(
								@mapEmployersID	int, 
								@EmployerName	varchar(50)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

IF EXISTS(SELECT mapEmployersID FROM mapEmployers WHERE mapEmployersID = @mapEmployersID)
	BEGIN
		--Update
		UPDATE 	[mapEmployers]
		SET		[EmployerName] = @EmployerName
		WHERE	[mapEmployersID] = @mapEmployersID
		AND		ISNULL(EmployerName,'') != ISNULL(@EmployerName,'')
		
	END
ELSE
	BEGIN
		--Insert
		INSERT INTO [mapEmployers]([mapEmployersID], [EmployerName])
		VALUES(@mapEmployersID, @EmployerName)
	
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

