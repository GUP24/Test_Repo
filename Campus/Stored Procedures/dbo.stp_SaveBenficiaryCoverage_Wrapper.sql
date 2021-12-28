SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SaveBenficiaryCoverage_Wrapper]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SaveBenficiaryCoverage_Wrapper]
GO
CREATE PROCEDURE [dbo].[stp_SaveBenficiaryCoverage_Wrapper]
(
	@strBencoverageNames	VARCHAR(200),
	@strBenCoverageValues	VARCHAR(3000),
	@intCode		SMALLINT OUTPUT
)
/******************************************************************************************
PROCEDURE NAME:	stp_SaveBenficiaryCoverage_Wrapper
AUTHOR:		Pradeep Kumar
DATE CREATED:	10/17/2002
DESCRIPTION:	Wrapper around stp_SaveBenficiaryCoverage to send one beneficiary at a time.
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
10/11/2004	yogesh			added logic to handle the "managebeneficiaries" assignment Date issue. This process did not update the 
							Assignment Date for a Beneficiary election.
2/17/2005	yogesh			expanded the @strBenCoverageValues to 3000 characters so that it can accomodate more than 25 beneficiaries at
							a time. TD 3087
********************************************************************************************/

AS
DECLARE @intResult 		INT,
	@intFound		INT,
	@strNewBenCovValues	VARCHAR(2000)


SET NOCOUNT ON
SET XACT_ABORT ON

BEGIN TRANSACTION
SELECT @intFound = 1
SELECT @intResult = 0
WHILE @intFound > 0
	BEGIN
	SELECT @intFound = CHARINDEX(";", @strBenCoverageValues)
--	Select @intFound
	
	IF @intFound > 0 AND @intResult = 0
		BEGIN
		SELECT @strNewBenCovValues = SUBSTRING(@strBenCoverageValues, 1, @intFound-1)
--		Select '1', @strBencoverageNames
--		Select '1', @strNewBenCovValues
		Set @intResult = -1 -- setting this to -1 so that the child procedure knows that Assignment Date needs to be worked on.
		EXEC stp_SaveBenficiaryCoverage  @strBencoverageNames, @strNewBenCovValues, @intResult OUTPUT				
		SELECT	@strBenCoverageValues = RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - @intFound)
		END
	ELSE
		BEGIN
--		Select '2', @strBencoverageNames
--		Select '2', @strBenCoverageValues
		Set @intResult = -1 -- setting this to -1 so that the child procedure knows that Assignment Date needs to be worked on.	
		EXEC stp_SaveBenficiaryCoverage  @strBencoverageNames, @strBenCoverageValues, @intResult OUTPUT		
		END
	END
	IF @intResult = 0
		BEGIN
		SELECT @intCode = 0
		COMMIT TRANSACTION
		END
	ELSE
		BEGIN
		SELECT @intCode = 1
		ROLLBACK TRANSACTION
		END	
		
SET XACT_ABORT OFF
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
