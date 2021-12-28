SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SaveNYBenficiaryCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SaveNYBenficiaryCoverage]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_SaveNYBenficiaryCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/19/2002
DESCRIPTION:	Save/Updates NextYearBenCvgPer
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
02/07/2003	Pradeep		Change float to decimal and add logic for Assignment date save.
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_SaveNYBenficiaryCoverage]
(
	@strBenCovoverageNames	VARCHAR(200),
	@strBenCoverageValues	VARCHAR(1000),
	@intCode		SMALLINT OUTPUT
)
WITH ENCRYPTION 
AS
SET NOCOUNT ON

-- NextYearBenCvgPer Table Variables
DECLARE	@PersonsID_NYBC		INT,
	@DependentsID_NYBC	INT,
	@ProductsID_NYBC	INT,
	@EmployersID_NYBC	INT,
	@IsPrimary_NYBC		SMALLINT,
	@Percentage_NYBC	DECIMAL(18,2),
	@AssignmentDate_NYBC	SMALLDATETIME,
	@EmployerKey_NYBC	VARCHAR(30),
	@DataChangeDate_NYBC	SMALLDATETIME,
	@AuditLogonID_NYBC	INT,	
	@Per 			Decimal(18,2),
	@IsP			Int
--Local Variables
DECLARE	@intRowCount		BIT

DECLARE	@DependentsID 		VARCHAR(10),
	@PersonsID  		VARCHAR(10),
	@ProductsID		VARCHAR(10),
	@isPrimary		VARCHAR(2),
	@Percentage		VARCHAR(20),
	@AuditLogonID 		VARCHAR(10),
	@EmployersID 		VARCHAR(10)

SELECT  @DependentsID = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))

SELECT  @PersonsID = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))

SELECT  @ProductsID = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))

SELECT  @EmployersID = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))

SELECT  @IsPrimary = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))

SELECT  @Percentage = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))

SELECT  @AuditLogonID = SUBSTRING(@strBenCoverageValues, 2, LEN(@strBenCoverageValues)-2)

SELECT @intCode = 1
IF @DependentsID <> -1
BEGIN
--	sET @AssignmentDate_NYBC = GETDATE()
	--Load Values
	SELECT 	@PersonsID_NYBC = PersonsID,
		@DependentsID_NYBC = DependentsID,
		@ProductsID_NYBC = ProductsID,
		@IsPrimary_NYBC = IsPrimary,
		@Percentage_NYBC = Percentage,
		@EmployerKey_NYBC = EmployerKey,
		@AssignmentDate_NYBC = AssignmentDate,
		@DataChangeDate_NYBC = DataChangeDate,
		@AuditLogonID_NYBC = AuditLogonID
	FROM NextYearBenCvgPer 
	WHERE PersonsID = @PersonsID
	AND ProductsID = @ProductsID
	AND DependentsID = @DependentsID
		
	SELECT @intRowCount = @@ROWCOUNT
	SELECT @Per = @Percentage_NYBC
	SELECT @IsP =  @IsPrimary_NYBC	
	--Assign Values
	SELECT	@PersonsID_NYBC = @PersonsID,
		@DependentsID_NYBC = @DependentsID,
		@ProductsID_NYBC = @ProductsID,
		@EmployersID_NYBC = @EmployersID,
		@IsPrimary_NYBC = @IsPrimary,
		@Percentage_NYBC = @Percentage,
		@DataChangeDate_NYBC = GetDate(),
		@AuditLogonId_NYBC = @AuditLogonID

	IF (NOT(@intRowCount > 0) AND NOT(@isPrimary = -1 OR @isPrimary = 2))
		BEGIN
		SELECT @AssignmentDate_NYBC = getdate()
		INSERT INTO NextYearBenCvgPer VALUES
		(
			@PersonsID_NYBC,
			@DependentsID_NYBC,
			@ProductsID_NYBC,
			@EmployersID_NYBC,
			@IsPrimary_NYBC,
			@Percentage_NYBC,
			@AssignmentDate_NYBC,
			@EmployerKey_NYBC,
			CONVERT(SMALLDATETIME,@DataChangeDate_NYBC),
			@AuditLogonId_NYBC
		)			
		SELECT @intCode = @@ERROR
		END
	ELSE
		BEGIN	
		If (@Per <> @Percentage_NYBC) or (@IsP <> @IsPrimary_NYBC)
			SET @AssignmentDate_NYBC  = getdate()
		UPDATE NextYearBenCvgPer
		SET 	IsPrimary = @IsPrimary_NYBC,
			Percentage = @Percentage_NYBC,
			AssignmentDate = @AssignmentDate_NYBC,
			EmployerKey = @EmployerKey_NYBC,
			DataChangeDate = CONVERT(SMALLDATETIME,@DataChangeDate_NYBC),
			AuditLogonId = @AuditLogonId_NYBC
		WHERE PersonsID = @PersonsID
		AND ProductsID = @ProductsID
		AND DependentsID = @DependentsID
		And EmployersID = @EmployersID
		SELECT @intCode = @@ERROR
	END	
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_SaveNYBenficiaryCoverage]  TO [eeCampus]
GO