/****** Object:  Stored Procedure dbo.sp_br_Fix_InvalidChar_Password    Script Date: 10/2/2006 3:33:53 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[sp_br_Fix_InvalidChar_Password]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Fix_InvalidChar_Password]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_Fix_InvalidChar_Password    Script Date: 10/2/2006 3:33:53 PM ******/


CREATE PROCEDURE [dbo].[sp_br_Fix_InvalidChar_Password]
	(
		@intJobsID 	as int
	)


AS

/******************************************************************
Purpose :	This Proc will remove invalid characters such as SPACES and
			Periods from the InitialPassword field.

Inputs  :   JobID
		
Returns :   None

Authors	:	Richard W Collins		07/25/2006

History:	

Notes:		

Sample:

exec 	sp_br_Fix_InvalidChar_Password	xxxxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intEmployersID	int

/*
DECLARE @intJobsID 	as int

SELECT	@intJobsID 	= xxxxx
*/




SELECT 	@intEmployersID = mapEmployersID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/***************************

	Replace Spaces with empty string
	
***************************/
EXEC sp_br_ReplaceField	@intEmployersID, @intJobsID, 'Persons50', 'InitialPassword', ' ', '', 0




/***************************

	Replace Periods with empty string
	
***************************/
EXEC sp_br_ReplaceField	@intEmployersID, @intJobsID, 'Persons50', 'InitialPassword', '.', '', 0


/***************************

	Replace Single Quote with empty string
	
***************************/
EXEC sp_br_ReplaceField	@intEmployersID, @intJobsID, 'Persons50', 'InitialPassword', '''''', '', 0


/***************************

	Replace tick mark ` with empty string
	
***************************/
EXEC sp_br_ReplaceField	@intEmployersID, @intJobsID, 'Persons50', 'InitialPassword', '`', '', 0



RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem populating the @intEmployersID'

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

