SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SaveBenficiaryCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SaveBenficiaryCoverage]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_SaveBenficiaryCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/16/2002
DESCRIPTION:	Save/Updates BeneficiaryCoveragePercents Table
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
02/07/2003	Pradeep		Change Float to decimal and add Assignment date logic.	
10/11/2004	yogesh			changed logic to handle changes to AssignmentDate from the "Manage Beneficiaries"  pages of
								Campus -- Admin
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_SaveBenficiaryCoverage]
(
	@strBencoverageNames	VARCHAR(200),
	@strBenCoverageValues	VARCHAR(1000),
	@intCode		SMALLINT OUTPUT
)

AS
SET NOCOUNT ON

-- BeneficiaryCoveragePercents Table Variables
DECLARE	@PersonsID_BCP		INT,
	@DependentsID_BCP	INT,
	@ProductsID_BCP		INT,
	@EmployersID_BCP	Int,
	@IsPrimary_BCP		TINYINT,
	@Percentage_BCP		DECIMAL(18,2),
	@AssignmentDate_BCP	SMALLDATETIME,
	@EmployerKey_BCP	VARCHAR(30),
	@DataChangeDate_BCP	DATETIME,
	@AuditLogonId_BCP	INT

--Local Variables
DECLARE @intRowCount		TINYINT


DECLARE	@DependentsID 		VARCHAR(10),
	@PersonsID  		VARCHAR(10),
	@ProductsID		VARCHAR(10),
	@EmployersID		VARCHAR(10),
	@isPrimary		VARCHAR(2),
	@Percentage		VARCHAR(20),
	@AuditLogonID 		VARCHAR(10),
	@AssignmentDate	VARCHAR(10)

Declare @iprocessFlag tinyint

Set @iprocessFlag = 0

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

if @intCode = -1 and (charindex('AssignmentDate',@strBencoverageNames,1) > 0)
	begin
		SELECT  @AuditLogonID = SUBSTRING(@strBenCoverageValues, 2, CHARINDEX(",", @strBenCoverageValues) -3)
		SELECT @strBenCoverageValues =  RIGHT(@strBenCoverageValues, LEN(@strBenCoverageValues) - CHARINDEX(",", @strBenCoverageValues))
		SELECT  @AssignmentDate = SUBSTRING(@strBenCoverageValues, 2, LEN(@strBenCoverageValues)-2)
		Set @iprocessFlag = 1
	end
Else
	begin
		SELECT  @AuditLogonID = SUBSTRING(@strBenCoverageValues, 2, LEN(@strBenCoverageValues)-2)
	end

Declare @Per decimal(18,2)
Declare @IsP Int

SELECT @intCode = 1
IF @PersonsID > 0
	BEGIN
	--Load values
	SET @intRowCount = 0
	SELECT 	@PersonsId_BCP = PersonsID,
		@DependentsID_BCP = DependentsID,
		@ProductsID_BCP = ProductsID,
		@EmployersID_BCP = EmployersID,
		@IsPrimary_BCP = IsPrimary,
		@Percentage_BCP = Percentage,
		@EmployerKey_BCP = EmployerKey,
		@AssignmentDate_BCP = AssignmentDate,
		@DataChangeDate_BCP = DataChangeDate,
		@AuditLogonId_BCP = AuditLogonId
	FROM BeneficiaryCoveragePercents 
	WHERE PersonsID = @PersonsID
	AND DependentsID = @DependentsID
	AND ProductsID = @ProductsID

--	SELECT @intRowCount = @@ROWCOUNT 
--	Select '@@ROWCOUNT', @@ROWCOUNT

	Select @intRowCount= count(*) 
	FROM BeneficiaryCoveragePercents 
	WHERE PersonsID = @PersonsID
	AND DependentsID = @DependentsID
	AND ProductsID = @ProductsID

	SET @Per = @Percentage_BCP
	SET @IsP = @IsPrimary_BCP

	--Assign Values
	SELECT 	@PersonsId_BCP = @PersonsID,
		@DependentsID_BCP = @DependentsID,
		@ProductsID_BCP = @ProductsID,
		@EmployersID_BCP = @EmployersID,
		@IsPrimary_BCP = @IsPrimary,
		@Percentage_BCP = @Percentage,
		@DataChangeDate_BCP = GetDate(),
		@AuditLogonId_BCP =@AuditLogonID

	IF (NOT(@intRowCount > 0) AND NOT(@isPrimary = -1 OR @isPrimary = 2))
		BEGIN
		if @iprocessFlag = 1
			Set @AssignmentDate_BCP = @AssignmentDate
		Else
			Set @AssignmentDate_BCP = getdate()
			
		--Select '@AssignmentDate_Inst', @AssignmentDate_BCP
		INSERT INTO BeneficiaryCoveragePercents VALUES
		(
			@PersonsId_BCP,
			@DependentsID_BCP,
			@ProductsID_BCP,
			@EmployersID_BCP,
			@IsPrimary_BCP,
			@Percentage_BCP,
			@AssignmentDate_BCP,
			@EmployerKey_BCP,
			@DataChangeDate_BCP,
			@AuditLogonId_BCP
		)
		END
	ELSE
		BEGIN
		--Select 'Per', @Per, @Percentage_BCP, 'IsP', @IsP, @IsPrimary_BCP, @DependentsID_BCP
		if @iprocessFlag = 0
			begin
				if (@Per <> @Percentage_BCP) or (@IsP <> @IsPrimary_BCP) 
					Set @AssignmentDate_BCP = GetDate()
			end
		else if @iprocessFlag = 1
			Set @AssignmentDate_BCP = @AssignmentDate

		--Select '@AssignmentDate_UPD', @AssignmentDate_BCP
		UPDATE BeneficiaryCoveragePercents
		SET 	IsPrimary = @IsPrimary_BCP,
			Percentage = @Percentage_BCP,
			AssignmentDate = @AssignmentDate_BCP,
			EmployerKey = @EmployerKey_BCP,
			DataChangeDate = @DataChangeDate_BCP,
			AuditLogonId = 	@AuditLogonId_BCP
		WHERE PersonsID = @PersonsId_BCP
		AND DependentsID = @DependentsID_BCP
		AND ProductsID = @ProductsID
		END		
	END

SELECT @intCode = @@ERROR

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
