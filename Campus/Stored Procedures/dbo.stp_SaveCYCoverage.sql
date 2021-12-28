SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SaveCYCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SaveCYCoverage]
GO
CREATE PROCEDURE [dbo].[stp_SaveCYCoverage]
(
	@EffectiveDate smalldatetime  = Null,
	@PersonsID int,
	@PersonsCoverageID int = Null,
	@EventsID int,
	@EventDate smalldatetime,
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@PCPName1 varchar(100)  = Null,
	@PCPName2 varchar(100) = Null,
	@EmptyFlag tinyint,
	@TaxFlag tinyint,
	@EOIRequiredFlag varchar(5),
	@CoverageLevelsID int = 0,
	@Volume decimal (18,4),
	@PayPeriodCostPre decimal(18,4),
	@GoalAmount decimal(18,4),
	@Rate decimal(18,4),
	@Premium decimal(8,4),
	@MonthlyCostPre decimal(18,4),
	@ApprovalFlag varchar(20) ,
	@ProofDocument varchar(100) = Null,
	@ProofRequiredDate smalldatetime = Null,
	@AuditLogonID int,
	@PayPeriodCostPost decimal(18,4),
	@MonthlyCostPost decimal(18,4),
	@EstPatient1 int = 0,
	@EstPatient2 int = 0,
	@VolumeAge int = 0,
	@OriginalVolume decimal(18,4)  = Null,
	@RatePer decimal(18,4) = 0,
	@LevelString varchar(100) = Null,
	@ApprovedOptionsID int = 0,
	@ApprovedVolume decimal(18,4)  = Null,
	@ApprovedCoverageLevelsID int = 0,
	@ApprovedLevelString varchar(100) = Null,
	@strDepCovNames		VARCHAR(600),
	@strDepCovValues 	VARCHAR(3000),
	@strBenCovNames		VARCHAR(600),
	@strBenCovValues 	VARCHAR(3000),
	@intSaveCYCov		BIT    OUTPUT  	-- 0 = Save Successfull
						-- 1 = Save Fail
)
/******************************************************************************************
PROCEDURE NAME:	stp_SaveCYCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/19/2002
DESCRIPTION:	Save/Updates Current Year coverage
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/

AS

DECLARE @intResult 		INT,
	@intFound		INT,
	@strNewDepCovValues	VARCHAR(2000),
	@strNewBenCovValues	VARCHAR(2000),
	@datEffDate		SMALLDATETIME,
	@intPerCov		INT,
	@intAppPerRecordID 	INT,
	@intEffEventID		INT,
	@dtEffEventDate		SMALLDATETIME


SET NOCOUNT ON
SET XACT_ABORT ON

BEGIN TRANSACTION
EXEC stp_SavePersonCoverage 	@EffectiveDate ,
								@PersonsID ,
								@PersonsCoverageID ,
								@EventsID ,
								@EventDate ,
								@EmployersID ,
								@ProductsID ,
								@OptionsID ,
								@PCPName1 ,
								@PCPName2 ,
								@EmptyFlag ,
								@TaxFlag ,
								@EOIRequiredFlag ,
								@CoverageLevelsID,
								@Volume ,
								@PayPeriodCostPre ,
								@GoalAmount ,
								@Rate ,
								@Premium ,
								@MonthlyCostPre ,
								@ApprovalFlag ,
								@ProofDocument ,
								@ProofRequiredDate ,
								@AuditLogonID ,
								@PayPeriodCostPost ,
								@MonthlyCostPost ,
								@EstPatient1 ,
								@EstPatient2 ,
								@VolumeAge ,
								@OriginalVolume ,
								@RatePer ,
								@LevelString ,
								@ApprovedOptionsID ,
								@ApprovedVolume ,
								@ApprovedCoverageLevelsID ,
								@ApprovedLevelString ,
								@intResult OUTPUT,
								@intAppPerRecordID OUTPUT,
								@datEffDate OUTPUT,
								@intPerCov OUTPUT,
								@intEffEventID OUTPUT,
								@dtEffEventDate OUTPUT 
--Select 'Person Save', @intResult
IF @intResult = 0
BEGIN
	IF LEN(@strDepCovNames) > 0
	BEGIN		

		SELECT @intFound = 1
		WHILE @intFound > 0
		BEGIN
			SELECT @intFound = CHARINDEX(";", @strDepCovValues)			
			IF @intFound > 0 AND @intResult = 0
				BEGIN
				SELECT @strNewDepCovValues = SUBSTRING(@strDepCovValues, 1, @intFound-1)
				EXEC stp_SaveDependentCoverage  @strDepCovNames, @strNewDepCovValues, @intAppPerRecordID ,@datEffDate, @intPerCov, @intEffEventID, @dtEffEventDate, @intResult OUTPUT
				SELECT	@strDepCovValues = RIGHT(@strDepCovValues, LEN(@strDepCovValues) - @intFound)
--				Select 'Dep Save 1 : ', @intResult
				END
			ELSE
				BEGIN				
				EXEC stp_SaveDependentCoverage  @strDepCovNames, @strDepCovValues, @intAppPerRecordID ,@datEffDate, @intPerCov, @intEffEventID, @dtEffEventDate, @intResult OUTPUT
--				Select 'Dep Save 2 : ', @intResult
				END
		END
		IF @intResult = 0
		BEGIN			
			IF LEN(@strBenCovNames) > 0
			BEGIN
				SELECT @intFound = 1
				WHILE @intFound > 0
				BEGIN
					SELECT @intFound = CHARINDEX(";", @strBenCovValues)
					IF @intFound > 0 AND @intResult = 0
					BEGIN
						SELECT @strNewBenCovValues = SUBSTRING(@strBenCovValues, 1, @intFound-1)
						EXEC stp_SaveBenficiaryCoverage  @strBenCovNames, @strNewBenCovValues, @intResult OUTPUT				
						SELECT	@strBenCovValues = RIGHT(@strBenCovValues, LEN(@strBenCovValues) - @intFound)
					END
					ELSE
					BEGIN
						EXEC stp_SaveBenficiaryCoverage  @strBenCovNames, @strBenCovValues, @intResult OUTPUT		
					END
				END
				IF @intResult = 0
				BEGIN
					SELECT @intSaveCYCov = 0
					COMMIT TRANSACTION
		
				END
				ELSE
				BEGIN
					SELECT @intSaveCYCov = 1
					ROLLBACK TRANSACTION
				END
			END
			ELSE
			BEGIN
				SELECT @intSaveCYCov = 0
				COMMIT TRANSACTION
			END
		END
		ELSE
		BEGIN
			SELECT @intSaveCYCov = 1
			ROLLBACK TRANSACTION
		END
	END
	ELSE IF LEN(@strBenCovNames) > 0
	BEGIN
		SELECT @intFound = 1
		WHILE @intFound > 0
		BEGIN
			SELECT @intFound = CHARINDEX(";", @strBenCovValues)
			IF @intFound > 0 AND @intResult = 0
			BEGIN
				SELECT @strNewBenCovValues = SUBSTRING(@strBenCovValues, 1, @intFound-1)
				EXEC stp_SaveBenficiaryCoverage  @strBenCovNames, @strNewBenCovValues, @intResult OUTPUT				
				SELECT	@strBenCovValues = RIGHT(@strBenCovValues, LEN(@strBenCovValues) - @intFound)
			END
			ELSE
			BEGIN
				EXEC stp_SaveBenficiaryCoverage  @strBenCovNames, @strBenCovValues, @intResult OUTPUT		
			END
		END
		IF @intResult = 0
		BEGIN
			SELECT @intSaveCYCov = 0
			COMMIT TRANSACTION
		END
		ELSE
		BEGIN
			SELECT @intSaveCYCov = 1
			ROLLBACK TRANSACTION
		END	
	END
	ELSE
	BEGIN
		SELECT @intSaveCYCov = 0
		COMMIT TRANSACTION
	END
END
ELSE
BEGIN	
	SELECT @intSaveCYCov = 1
	ROLLBACK TRANSACTION
END
SET XACT_ABORT OFF
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
