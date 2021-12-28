--Begin Test Data
Declare @PersonsID int, @AuditLogonID int
Select @PersonsID = 7, @AuditLogonID = -2
--End Test Data

--Begin Variable Declaration
Declare @i tinyint,@j tinyint,@ProductCount tinyint,@PaymentCount tinyint,
	@PersonProductBalance decimal(18,2),@PaidThroughDate smalldatetime,
	@PremiumPaymentID int,@ProductsID int,@PaymentAmount decimal(18,2),@PaymentDate smalldatetime
	
Declare	@ProductList Table(
	ProcessOrder int identity(1,1),
	ProductsID int,
	MonthlyPremium decimal(18,2),
	PaidThroughDate smalldatetime)

Declare	@PremiumPayment Table(
	ProcessOrder int identity(1,1),
	PremiumPaymentID int,
	PaymentAmount int,
	PaymentDate smalldatetime)
--End Variable Declaration

--Begin Variable Initilization
Set @i = 1
Set @PersonProductBalance = 0
--End Variable Initilizationn

INSERT INTO @ProductList (ProductsID,MonthlyPremium,PaidThroughDate)
SELECT	prod.ProductsID,MonthlyPremium,PaidThroughDate
FROM	PersonCoverage pc
	INNER JOIN Products prod on pc.ProductsID = prod.ProductsID
WHERE	pc.PersonsID = @PersonsID 
	AND PremiumProcessingOrder > 0 
	AND MonthlyPremium > 0
	AND (PaidThroughDate < getDate() OR PaidThroughDate IS NULL)
ORDER BY PremiumProcessingOrder

Set @ProductCount = @@RowCount

While @i <= @ProductCount
	BEGIN
		SELECT	@ProductsID = ProductsID, @MonthlyPremium = MonthlyPremium
			@PaidThroughDate = PaidThroughDate
		FROM	@ProductList
		WHERE	ProcessOrder = @i

		DELETE FROM @PremiumPayment --Clean out this table because it is reused
		Set @j = 1

		INSERT INTO @PremiumPayment (PremiumPaymentID,PaymentAmount,PaymentDate)
		SELECT	PremiumPaymentID,PaymentAmount,PaymentDate
		FROM	PremiumPayment
		WHERE	PersonsID = @PersonsID AND ProductsID = @ProductsID
		ORDER BY PaymentDate
		
		Set @PaymentCount = @@RowCount

		While @j <= @PaymentCount
			BEGIN
				SELECT 	@PremiumPaymentID = PremiumPaymentID,
					@PaymentAmount = PaymentAmount,
					@PaymentDate = PaymentDate
				FROM	@PremiumPayment
				WHERE	ProcessOrder = @j

				Set @PersonProductBalance = @PersonProductBalance + @PaymentAmount
				EXEC stp_I_PremiumPaymentProcessed @PremiumPaymentID, @AuditLogonID

				If @PersonProductBalance >= @MonthlyPremium
					BEGIN
------------------------------------------------Calculate Dates
						EXEC stp_I_PremiumAllocation @PersonsID,@ProductsID,@MonthlyPremium,
							@PaidThroughDate,@AuditLogonID
						Set @PersonProductBalance = @PersonProductBalance - @MonthlyPremium
------------------------------------------------Update PersonCoverage Record (CoverageBeginDate and PaidThrough
						If @PaidThroughDate > getdate()
							BEGIN
								SELECT 	@PersonProductBalance = @PersonProductBalance + SUM(PaymentAmount)
								FROM	@PremiumPayment
								WHERE	ProcessOrder > @j

								EXEC stp_M_PremiumPersonProductBalance @PersonsID, @ProductsID, @PersonProductBalance, @AuditLogonID
								
								While @j >= @PaymentCount
									BEGIN
										SELECT @PremiumPaymentID = PremiumPaymentID FROM @PremiumPayment WHERE ProcessOrder = @k
										EXEC stp_I_PremiumPaymentProcessed @PremiumPaymentID, @AuditLogonID
										Set @j = @j + 1
									END

								GOTO NextProductRecord
							END
					END
				Set @j = @j + 1
			END
		NextProductRecord:
		If @PersonProductBalance > 0
			EXEC stp_M_PremiumPersonProductBalance @PersonsID, @ProductsID, @PersonProductBalance, @AuditLogonID
		Set @PersonProductBalance = 0
		Set @i = @i + 1
	END

