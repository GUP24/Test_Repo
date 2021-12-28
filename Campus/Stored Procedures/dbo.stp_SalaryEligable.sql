SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SalaryEligable]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SalaryEligable]
GO
CREATE PROCEDURE [dbo].[stp_SalaryEligable]
(
	@intPersonID	INT,
	@intProductsID	INT,
	@intPositionID	TINYINT,
	@blnSalElg	TINYINT OUTPUT
)
/******************************************************************************************
PROCEDURE NAME:	stp_SalaryEligable
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
06/25/2002	PK		Change Salary Cal logic and others
06/26/2003  KB      Changed how @fltSalary was being converted to a string. str() function was rounding
    the value. ttweb 4666
********************************************************************************************/
WITH ENCRYPTION
AS
SET NOCOUNT ON

DECLARE @intSalElg	INT,
	@intSalMinElg	INT,
	@fltSalMinAmt	FLOAT(53),
	@intSalMinProc	INT,
	@intSalMaxProc	INT,
	@fltSalary	FLOAT(53),
	@intSalMaxElg	INT,
	@fltSalMaxAmt	FLOAT(53),
	@strMinCondition VARCHAR(4),
	@strMaxCondition VARCHAR(4),
	@intSalType	int

DECLARE @strSQL 	NVARCHAR(100),
	@strVar		NVARCHAR(100)

IF @intPositionID = 2 -- Current Year
	BEGIN
	SELECT 	@intSalElg = SalaryEligibilityFlag,
		@intSalMinElg = SalaryMinCheckFlag,
		@intSalMaxElg = SalaryMaxCheckFlag,
		@fltSalMinAmt = SalaryEligibilityMinAmount,
		@intSalMinProc = SalaryEligibilityMinProcessFlag,
		@fltSalMaxAmt = SalaryEligibilityMaxAmount,
		@intSalMaxProc = SalaryEligibilityMaxProcessFlag,
		@intSalType = SalaryTypesID
	FROM Products
	WHERE ProductsId = @intProductsID

	EXEC dbo.STP_GetSalaryValueBySalaryType @intPersonID, @intSalType, 0, @fltSalary output

	SELECT @strMinCondition = (CASE @intSalMinProc 	WHEN 1 THEN '<' WHEN 2 THEN '>' WHEN 3 THEN '>=' WHEN 4 THEN '<='
				WHEN 5 THEN '=' WHEN 6 THEN '<>' END)

	SELECT @strMaxCondition = (CASE @intSalMaxProc WHEN 1 THEN '<' WHEN 2 THEN '>' WHEN 3 THEN '>=' WHEN 4 THEN '<='
				WHEN 5 THEN '=' WHEN 6 THEN '<>' END)

	IF @intSalElg = 0
		SELECT @blnSalElg = 1
	ELSE
		BEGIN
		SELECT @blnSalElg = 0	
		IF @intSalMinElg = 1
		BEGIN

			SELECT @strSQL = N'' + 'IF ' + convert(nvarchar, @fltSalary) + " " + @strMinCondition + " " + STR(@fltSalMinAmt) + " SELECT @blnSalElg = 1 ELSE SELECT @blnSalElg = 0" 
			SELECT @strVar = N'' + '@blnSalElg bit OUTPUT '
			EXEC sp_executesql @strSQL, @strVar, @blnSalElg OUTPUT
			If @blnSalElg = 0 -- False
				Begin
				return
				end

		END
		IF @intSalMaxElg = 1
		BEGIN		
				
			SELECT @strSQL = N'' + 'IF ' + convert(nvarchar, @fltSalary) + " " + @strMaxCondition + " " + STR(@fltSalMaxAmt) + " SELECT @blnSalElg = 1 ELSE SELECT @blnSalElg = 0" 
			SELECT @strVar = N'' + '@blnSalElg bit OUTPUT '
			EXEC sp_executesql @strSQL, @strVar, @blnSalElg OUTPUT	

		END
		END
	END
ELSE IF @intPositionID = 1 -- Next Year
	BEGIN
	SELECT 	@intSalElg = SalaryEligibilityFlag,
		@intSalMinElg = SalaryMinCheckFlag,
		@intSalMaxElg = SalaryMaxCheckFlag,
		@fltSalMinAmt = SalaryEligibilityMinAmount,
		@intSalMinProc = SalaryEligibilityMinProcessFlag,
		@fltSalMaxAmt = SalaryEligibilityMaxAmount,
		@intSalMaxProc = SalaryEligibilityMaxProcessFlag,
		@intSalType = SalaryTypesID
	FROM NextYearProducts
	WHERE ProductsId = @intProductsID

	EXEC dbo.STP_GetSalaryValueBySalaryType @intPersonID, @intSalType, 1, @fltSalary output
	
	SELECT @strMinCondition = (CASE @intSalMinProc 	WHEN 1 THEN '<' WHEN 2 THEN '>' WHEN 3 THEN '>=' WHEN 4 THEN '<='
				WHEN 5 THEN '=' WHEN 6 THEN '<>' END)

	SELECT @strMaxCondition = (CASE @intSalMaxProc WHEN 1 THEN '<' WHEN 2 THEN '>' WHEN 3 THEN '>=' WHEN 4 THEN '<='
				WHEN 5 THEN '=' WHEN 6 THEN '<>' END)


	IF @intSalElg = 0
		SELECT @blnSalElg = 1
	ELSE
	BEGIN
		SELECT @blnSalElg = 0	
		IF @intSalMinElg = 1
		BEGIN

			SELECT @strSQL = N'' + 'IF ' + convert(nvarchar, @fltSalary) + " " + @strMinCondition + " " + STR(@fltSalMinAmt) + " SELECT @blnSalElg = 1 ELSE SELECT @blnSalElg = 0" 
			SELECT @strVar = N'' + '@blnSalElg bit OUTPUT '
			EXEC sp_executesql @strSQL, @strVar, @blnSalElg OUTPUT
			--Select @strSQL
			If @blnSalElg = 0 -- False
				Begin
				return
				end

		END
		IF @intSalMaxElg = 1
		BEGIN		

			SELECT @strSQL = N'' + 'IF ' + convert(nvarchar, @fltSalary) + " " + @strMaxCondition + " " + STR(@fltSalMaxAmt) + " SELECT @blnSalElg = 1 ELSE SELECT @blnSalElg = 0" 
			SELECT @strVar = N'' + '@blnSalElg bit OUTPUT '
			EXEC sp_executesql @strSQL, @strVar, @blnSalElg OUTPUT
--			Select @strSQL		
		END
	END
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_SalaryEligable]  TO [eeCampus]
GO