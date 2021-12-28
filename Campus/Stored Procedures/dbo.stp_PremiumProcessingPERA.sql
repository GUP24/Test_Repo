IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_PremiumProcessingPERA]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PremiumProcessingPERA]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_PremiumProcessingPERA
	@PersonsID int
AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_PremiumProcessingPERA
	-- Purpose	: Allocate Premiums for PERA per person
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/18/2005

	-- Modifications:
	
Date			Name			Description
9/2/2005		Carlis Knight		Use Pay Date to calculate effective date
						Bring pending effective in past and make partial payments if needed
**********************************************************************************************************************************************/

SET NOCOUNT ON

--Begin Test Data
--Declare @PersonsID int
--Set @PersonsID = 215377
--End Test Data

--Begin Declaration Section
Declare	@tblPersonCoverage Table(
	ProductsID int,
	MonthlyCostPost decimal(18,2),
	AppMonthlyCostPost decimal(18,2),
	PaidThroughDate smalldatetime,
	PremiumProcessingOrder tinyint,
	CoverageEndDate smalldatetime,
	AppCoverageChangeDate smalldatetime)

Declare	@tblAppPersonCoverage Table(
	ProductsID int,
	SaveOrder int)

Create Table #tblCoverage(
	ProcessOrder int identity(1,1),
	ProductsID int,
	MonthlyCostPost decimal(18,2),
	AppMonthlyCostPost decimal(18,2),
	PaidThroughDate smalldatetime,
	CoverageEndDate smalldatetime,
	AppCoverageChangeDate smalldatetime)

Create Table #tblPremiumPayment(
	ProcessOrder int identity(1,1),
	PremiumPaymentID int,
	PaymentAmount decimal(18,2),
	PaymentDate smalldatetime)

Declare @dtEndOfPreviousMonth smalldatetime, @dtEndOfProcessingMonth smalldatetime, @dtPTD smalldatetime, @intProductCount tinyint, 
	@dtNewCoverageBeginDate smalldatetime, @intPaymentCount tinyint, @intPremiumAllocationID int,  @i tinyint, 
	@j tinyint, @dtMinPaidThroughDate smalldatetime, @decTotalBalance decimal(18,2), @decCurrentBalance decimal(18,2),
	@intProductsID int, @decMonthlyCostPost decimal(18,2), @decAppMonthlyCostPost decimal(18,2), @blnAllCurrent varchar(5),
	@dtPaidThroughDate smalldatetime, @intPremiumPaymentID int, @decPaymentAmount decimal(18,2), @RowCount int,
	@dtPaymentDate smalldatetime, @dtActualMinPTD smalldatetime, @dtCoverageEndDate smalldatetime,
	@decAllocationAmount decimal(18,2), @dtAppCoverageChangeDate smalldatetime, @intPartialAllocationsCount int,
	@decPartialAllocationAmount decimal(18,2)
--End Declaration Section

--Begin Variable Initilization
Set @j = 1
Set @dtEndOfPreviousMonth = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))
Set @dtEndOfProcessingMonth = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate())+1,0))
Set @blnAllCurrent = 'True'
--End Variable Initilization

--Get the current coverage records into a table variable
INSERT INTO @tblPersonCoverage (ProductsID,MonthlyCostPost,PaidThroughDate,PremiumProcessingOrder,CoverageEndDate)
SELECT	p.ProductsID,pc.MonthlyCostPost,pc.PaidThroughDate,p.PremiumProcessingOrder,pc.CoverageEndDate
FROM	Products p
	INNER JOIN PersonCoverage pc ON p.ProductsID=pc.ProductsID
WHERE	PersonsID = @PersonsID
	AND PremiumProcessingOrder > 0 
	AND MonthlyCostPost > 0
	AND PaidThroughDate < getDate()
	AND (CoverageEndDate IS NULL OR CoverageEndDate > PaidThroughDate)

--Get the latest SaveOrder for each product in AppPersonCoverage
INSERT INTO @tblAppPersonCoverage (ProductsID,SaveOrder)
SELECT	pc.ProductsID, MAX(SaveOrder)
FROM	Products p
	INNER JOIN AppPersonCoverage pc ON p.ProductsID = pc.ProductsID
WHERE	PersonsID = @PersonsID
	AND PremiumProcessingOrder > 0 
	AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
	AND pc.CoverageChangeDate < getdate()
GROUP BY pc.ProductsID

--Reject all AppPersonCoverage records that are not the latest
UPDATE 	apc 
SET	eeApprovalFlagID = 4, RejectionReason = 'Premium Processing - A later record was found',
	AuditLogonID = -5
FROM 	apppersoncoverage apc 
	INNER JOIN @tblApppersonCoverage tapc on apc.ProductsID=tapc.ProductsID
WHERE 	PersonsID=@PersonsID 
	AND apc.SaveOrder < tapc.SaveOrder 

--Update the table variable with the latest premium that is in AppPersonCoverage
UPDATE 	pc
SET	AppMonthlyCostPost = apc.MonthlyCostPost, AppCoverageChangeDate = apc.CoverageChangeDate
FROM	@tblPersonCoverage pc
	INNER JOIN @tblAppPersonCoverage tapc ON pc.ProductsID = tapc.ProductsID
	INNER JOIN AppPersonCoverage apc ON pc.ProductsID = apc.ProductsID AND apc.PersonsID = @PersonsID
WHERE 	apc.CoverageChangeDate < getdate()

--Get records from AppPersonCoverage that are not currently in PersonCoverage
INSERT INTO @tblPersonCoverage (ProductsID,AppMonthlyCostPost,PaidThroughDate,PremiumProcessingOrder,CoverageEndDate,
	AppCoverageChangeDate)
SELECT	p.ProductsID,pc.MonthlyCostPost,pc.PaidThroughDate,p.PremiumProcessingOrder,pc.CoverageEndDate,
	pc.CoverageChangeDate
FROM	Products p
	INNER JOIN AppPersonCoverage pc ON p.ProductsID = pc.ProductsID
	INNER JOIN @tblAppPersonCoverage apc ON p.ProductsID = apc.ProductsID AND pc.SaveOrder = apc.SaveOrder
WHERE	PersonsID = @PersonsID
	AND p.ProductsID NOT IN (SELECT ProductsID FROM @tblPersonCoverage)
	AND (pc.CoverageEndDate IS NULL OR CoverageEndDate > getdate())
	AND pc.CoverageChangeDate < getdate()

--Get all payment data
INSERT INTO #tblPremiumPayment (PremiumPaymentID,PaymentAmount,PaymentDate)
SELECT 	PremiumPaymentID,PaymentAmount,PaymentDate
FROM	PremiumPayment
WHERE	PersonsID = @PersonsID
ORDER BY PaymentDate, PremiumPaymentID

Set @intPaymentCount = @@RowCount

--Initialize the balance variables.
SELECT 	@decCurrentBalance = Balance FROM PremiumPersonProductBalance WHERE PersonsID = @PersonsID AND ProductsID = 0
SET 	@decTotalBalance = IsNULL((SELECT SUM(PaymentAmount) FROM #tblPremiumPayment),0) + IsNull(@decCurrentBalance,0) 

--If the total balance is 0 or negative, don't attempt to allocate any premiums - just process the payments.
If @decTotalBalance <= 0 GOTO CleanUp

--Initialize a variable with the earliest PaidThroughDate for records in PersonCoverage.  
--This must be current (end of previous month) prior to processing any AppPersonCoverage records.
SELECT 	@dtActualMinPTD = Min(PaidThroughDate) 
FROM 	@tblPersonCoverage
WHERE	PaidThroughDate IS NOT NULL


--Put the records in another table variable in the correct processing order
If @dtActualMinPTD < @dtEndOfPreviousMonth
	--This will process only coverages that need catch up payments
	INSERT INTO #tblCoverage (ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,CoverageEndDate,
		AppCoverageChangeDate)
	SELECT	ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,CoverageEndDate,AppCoverageChangeDate
	FROM	@tblPersonCoverage 
	WHERE	PaidThroughDate = @dtActualMinPTD
	ORDER BY PaidThroughDate, PremiumProcessingOrder
Else
	INSERT INTO #tblCoverage (ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,CoverageEndDate,
		AppCoverageChangeDate)
	SELECT	ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,CoverageEndDate,AppCoverageChangeDate
	FROM	@tblPersonCoverage 
	ORDER BY PremiumProcessingOrder

Set @intProductCount = @@RowCount

BeginProcessing:

--This is necessary because records are deleted from #tblCoverage when the PaidThroughDate = End of current month.
SET @i = (SELECT MIN(ProcessOrder) FROM #tblCoverage)

While @i <= @intProductCount
	BEGIN
		BeginProcessingLoop:

		SELECT 	@intProductsID = ProductsID, @decMonthlyCostPost = MonthlyCostPost,
			@decAppMonthlyCostPost = AppMonthlyCostPost, @dtPaidThroughDate = PaidThroughDate,
			@dtCoverageEndDate = CoverageEndDate, @dtAppCoverageChangeDate = AppCoverageChangeDate
		FROM	#tblCoverage
		WHERE	ProcessOrder = @i

		IF (	(@dtActualMinPTD = @dtEndOfPreviousMonth OR @dtActualMinPTD IS Null)	-- All coverages current
			AND (@decAppMonthlyCostPost > @decMonthlyCostPost 			-- Pending is increase
				OR @decMonthlyCostPost IS Null)					-- Or no current coverage
			AND @decTotalBalance >= @decAppMonthlyCostPost				
			AND @blnAllCurrent = 'True')						-- Nothing already processed is still in arrears

			BEGIN
				-- Move enough to the current balance to make a full pending allocation
				While IsNull(@decCurrentBalance,0) < @decAppMonthlyCostPost
						AND @j <= @intPaymentCount
					BEGIN
						EXEC stp_ProcessPremiumPayment @j, @decCurrentBalance, 
							@j OUTPUT, @decCurrentBalance OUTPUT, @dtPaymentDate OUTPUT
					END

				-- Process one payment to capture a payment date 
				-- This only happens when there is enough beginning balance to make an allocation
				If @dtPaymentDate IS Null
					EXEC stp_ProcessPremiumPayment @j, @decCurrentBalance, 
						@j OUTPUT, @decCurrentBalance OUTPUT, @dtPaymentDate OUTPUT

				-- if payment date >= effective date, calculate effective date as 1st of month following payment
				-- otherwise, use app record effective date as effective date
				If (DATEDIFF(mm,@dtPaymentDate,@dtAppCoverageChangeDate) <= 0)
					SET @dtNewCoverageBeginDate = DATEADD(mm,DATEDIFF(m,0,@dtPaymentDate)+1,0)
				Else 
					SET @dtNewCoverageBeginDate = @dtAppCoverageChangeDate

				-- Check for partial allocation need - no PTD advance
				-- This sets the pending coverage effective at the proper date in the past.
				If @dtPaidThroughDate > @dtNewCoverageBeginDate
					BEGIN
						-- Calculate monthly and total partial allocation premiums
						SET @decAllocationAmount = @decAppMonthlyCostPost - @decMonthlyCostPost
						SET @intPartialAllocationsCount = DATEDIFF(mm,@dtNewCoverageBeginDate,@dtPaidThroughDate) + 1
						SET @decPartialAllocationAmount = @decAllocationAmount * @intPartialAllocationsCount
						SET @dtPTD = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(mm,0,@dtNewCoverageBeginDate)+1,0))

						If  @decTotalBalance >= @decPartialAllocationAmount
							BEGIN
								-- Move enough to the current balance to pay for ALL partial allocations needed
								While IsNull(@decCurrentBalance,0) < @decPartialAllocationAmount 
										AND @j <= @intPaymentCount
									BEGIN
										EXEC stp_ProcessPremiumPayment @j, @decCurrentBalance, 
											@j OUTPUT, @decCurrentBalance OUTPUT, @dtPaymentDate OUTPUT
									END

								-- Set the pending coverage active
								Exec stp_M_PremiumPersonCoverage 
									@PersonsID,@intProductsID,@dtPaidThroughDate,@dtNewCoverageBeginDate,-5,@RowCount output

								-- Process all partial allocations needed
								While @dtPTD <= @dtPaidThroughDate
									BEGIN
										Exec stp_I_PremiumAllocation 
											@PersonsID,@intProductsID,@decAllocationAmount,@dtPTD,-5,@intPremiumAllocationID output
										SET @decCurrentBalance = IsNull(@decCurrentBalance,0) - @decAllocationAmount
										SET @decTotalBalance = IsNull(@decTotalBalance,0) - @decAllocationAmount
										SET @dtPTD = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(m,0,DATEADD(mm,1,@dtPTD))+1,0))
									END

								-- Move the app information into the pc columns
								UPDATE 	#tblCoverage
								SET	MonthlyCostPost = AppMonthlyCostPost,
									AppMonthlyCostPost = NULL,
									AppCoverageChangeDate = NULL,
									PaidThroughDate = @dtPaidThroughDate
								WHERE	ProcessOrder = @i
		
								UPDATE 	@tblPersonCoverage
								SET	MonthlyCostPost = AppMonthlyCostPost,
									AppMonthlyCostPost = NULL,
									AppCoverageChangeDate = NULL,
									PaidThroughDate = @dtPaidThroughDate
								WHERE	ProductsID = @intProductsID

								SET @decAppMonthlyCostPost = Null

								-- now see if the PTD can be advanced with the updated information
								GOTO BeginProcessingLoop
							END
						Else
							BEGIN
								-- Delete the pending payment coverage information
								UPDATE 	#tblCoverage
								SET	AppMonthlyCostPost = NULL,
									AppCoverageChangeDate = NULL
								WHERE	ProcessOrder = @i
		
								UPDATE 	@tblPersonCoverage
								SET	AppMonthlyCostPost = NULL,
									AppCoverageChangeDate = NULL
								WHERE	ProductsID = @intProductsID

								SET @decAppMonthlyCostPost = Null

								-- now see if the PTD can be advanced for the current coverage
								GOTO BeginProcessingLoop
							END
					END
				-- No partial allocation is needed.
				Else
					BEGIN
						If @dtNewCoverageBeginDate < getdate()
							BEGIN
								-- Advance the PTD one month
								If @dtPaidThroughDate IS Null
									SET @dtPTD = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(m,0,@dtNewCoverageBeginDate)+1,0))
								Else
									SET @dtPTD = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(m,0,DATEADD(mm,1,@dtPaidThroughDate))+1,0))
		
								SET @decAllocationAmount = @decAppMonthlyCostPost
		
								Exec stp_I_PremiumAllocation 
									@PersonsID,@intProductsID,@decAllocationAmount,@dtPTD,-5,@intPremiumAllocationID output
				
								Exec stp_M_PremiumPersonCoverage 
									@PersonsID,@intProductsID,@dtPTD,@dtNewCoverageBeginDate,-5,@RowCount output
				
								SET @decCurrentBalance = IsNull(@decCurrentBalance,0) - @decAllocationAmount
								SET @decTotalBalance = IsNull(@decTotalBalance,0) - @decAllocationAmount
							END

						Exec stp_M_PremiumPersonCoverage 
							@PersonsID,@intProductsID,@dtPTD,@dtNewCoverageBeginDate,-5,@RowCount output
				
				
						If @dtPTD = @dtEndOfProcessingMonth
							DELETE @tblPersonCoverage WHERE ProductsID = @intProductsID
						Else
							BEGIN
								-- Move the app information into the pc columns
								UPDATE 	#tblCoverage
								SET	MonthlyCostPost = AppMonthlyCostPost,
									AppMonthlyCostPost = NULL,
									AppCoverageChangeDate = NULL,
									PaidThroughDate = @dtPTD
								WHERE	ProcessOrder = @i
		
								UPDATE 	@tblPersonCoverage
								SET	MonthlyCostPost = AppMonthlyCostPost,
									AppMonthlyCostPost = NULL,
									AppCoverageChangeDate = NULL,
									PaidThroughDate = @dtPTD
								WHERE	ProductsID = @intProductsID

								SET @decAppMonthlyCostPost = Null

								-- now see if the PTD can be advanced with the updated information
								If @dtPTD <= @dtActualMinPTD
									GOTO BeginProcessingLoop

							END
					END
			END

		-- Go ahead and approve decreases if PTD is caught up to Effective Date
		Else If (DATEDIFF(mm,@dtPaidThroughDate,@dtAppCoverageChangeDate) = 1
				AND @decAppMonthlyCostPost < @decMonthlyCostPost
				AND @decTotalBalance >= @decAppMonthlyCostPost) 
			BEGIN
				-- Reset coverage effective date to pending effective date
				Set @dtNewCoverageBeginDate = @dtAppCoverageChangeDate

				While IsNull(@decCurrentBalance,0) < @decAppMonthlyCostPost AND @j <= @intPaymentCount
					BEGIN
						EXEC stp_ProcessPremiumPayment @j, @decCurrentBalance, 
							@j OUTPUT, @decCurrentBalance OUTPUT, @dtPaymentDate OUTPUT
					END

				-- Don't allocate if going to OptOut and don't advance the PaidThroughDate
				If (@decAppMonthlyCostPost > 0)
					BEGIN
						SET @dtPTD = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(m,0,DATEADD(mm,1,@dtPaidThroughDate))+1,0))

						Exec stp_I_PremiumAllocation 
							@PersonsID,@intProductsID,@decAppMonthlyCostPost,@dtPTD,-5,@intPremiumAllocationID output
					END
				Else
					SET @dtPTD = @dtPaidThroughDate

				Exec stp_M_PremiumPersonCoverage 
					@PersonsID,@intProductsID,@dtPTD,@dtNewCoverageBeginDate,-5,@RowCount output

				SET @decCurrentBalance = IsNull(@decCurrentBalance,0) - @decAppMonthlyCostPost
				SET @decTotalBalance = IsNull(@decTotalBalance,0) - @decAppMonthlyCostPost

				-- Can new coverage PTD be advanced any more?
				If @decAppMonthlyCostPost = 0 OR @dtPTD = @dtEndOfProcessingMonth OR @dtPTD >= @dtCoverageEndDate
					DELETE @tblPersonCoverage WHERE ProductsID = @intProductsID
				Else
					UPDATE 	@tblPersonCoverage
					SET	MonthlyCostPost = AppMonthlyCostPost,
						AppMonthlyCostPost = NULL,
						AppCoverageChangeDate = NULL,
						PaidThroughDate = @dtPTD
					WHERE	ProductsID = @intProductsID
			END
		--This section is for PersonCoverage records
		Else If @decTotalBalance >= @decMonthlyCostPost 
			AND (@dtPaidThroughDate < @dtEndOfPreviousMonth OR @dtActualMinPTD = @dtEndOfPreviousMonth)
			BEGIN  
				While IsNull(@decCurrentBalance,0) < @decMonthlyCostPost AND @j <= @intPaymentCount
					BEGIN
						EXEC stp_ProcessPremiumPayment @j, @decCurrentBalance, 
							@j OUTPUT, @decCurrentBalance OUTPUT, @dtPaymentDate OUTPUT
					END
				
				SET @dtPTD = DATEADD(dd,-1,DATEADD(mm,DATEDIFF(m,0,DATEADD(mm,1,@dtPaidThroughDate))+1,0))

				Exec stp_I_PremiumAllocation 
					@PersonsID,@intProductsID,@decMonthlyCostPost,@dtPTD,-5,@intPremiumAllocationID output
				Exec stp_M_PremiumPersonCoverage 
					@PersonsID,@intProductsID,@dtPTD,NULL,-5,@RowCount output

				SET @decCurrentBalance = IsNull(@decCurrentBalance,0) - @decMonthlyCostPost
				SET @decTotalBalance = IsNull(@decTotalBalance,0) - @decMonthlyCostPost
				
				If @dtPTD = @dtEndOfProcessingMonth OR @dtPTD >= @dtCoverageEndDate
					DELETE @tblPersonCoverage WHERE ProductsID = @intProductsID
				Else 
					UPDATE @tblPersonCoverage SET PaidThroughDate = @dtPTD WHERE ProductsID = @intProductsID
			END
		Else If @decTotalBalance < @decMonthlyCostPost
			BEGIN
				DELETE @tblPersonCoverage WHERE ProductsID = @intProductsID

				If @dtPaidThroughDate < @dtEndOfPreviousMonth
					Set @blnAllCurrent = 'False'
			END

		NextProduct:
		Set @i = @i + 1
	END

TRUNCATE TABLE #tblCoverage

SELECT 	@dtActualMinPTD = Min(PaidThroughDate) 
FROM 	@tblPersonCoverage
WHERE	PaidThroughDate IS NOT NULL

If @dtActualMinPTD = @dtEndOfPreviousMonth
	SELECT 	@dtMinPaidThroughDate = Min(PaidThroughDate) 
	FROM 	@tblPersonCoverage 
	WHERE 	MonthlyCostPost <= @decTotalBalance OR AppMonthlyCostPost <= @decTotalBalance
Else If Exists(	SELECT * FROM @tblPersonCoverage 
		WHERE (DATEDIFF(mm,PaidThroughDate,AppCoverageChangeDate) = 1
				AND AppMonthlyCostPost < MonthlyCostPost
				AND @decTotalBalance >= AppMonthlyCostPost))
	SELECT 	@dtMinPaidThroughDate = Min(PaidThroughDate) 
	FROM 	@tblPersonCoverage 
	WHERE 	MonthlyCostPost <= @decTotalBalance OR AppMonthlyCostPost <= @decTotalBalance
Else
	SELECT 	@dtMinPaidThroughDate = Min(PaidThroughDate) 
	FROM 	@tblPersonCoverage 
	WHERE 	MonthlyCostPost <= @decTotalBalance

If (@dtMinPaidThroughDate = @dtEndOfPreviousMonth AND @dtActualMinPTD = @dtEndOfPreviousMonth) 
						OR (@dtMinPaidThroughDate < @dtEndOfPreviousMonth)
	BEGIN
		--Put the records in #tblCoverage in the correct processing order
		If @dtActualMinPTD < @dtEndOfPreviousMonth
			--This will process only coverages that need catch up payments
			INSERT INTO #tblCoverage (ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,
				CoverageEndDate,AppCoverageChangeDate)
			SELECT	ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,CoverageEndDate,
				AppCoverageChangeDate
			FROM	@tblPersonCoverage 
			WHERE	PaidThroughDate = @dtActualMinPTD
			ORDER BY PaidThroughDate, PremiumProcessingOrder
		Else
			INSERT INTO #tblCoverage (ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,
				CoverageEndDate,AppCoverageChangeDate)
			SELECT	ProductsID,MonthlyCostPost,AppMonthlyCostPost,PaidThroughDate,CoverageEndDate,
				AppCoverageChangeDate
			FROM	@tblPersonCoverage 
			ORDER BY PremiumProcessingOrder

		Set @intProductCount = @@RowCount

		GOTO BeginProcessing
	END

CleanUp:
While @j <= @intPaymentCount
	BEGIN
		EXEC stp_ProcessPremiumPayment @j, @decCurrentBalance, 
			@j OUTPUT, @decCurrentBalance OUTPUT, @dtPaymentDate OUTPUT
	END

Exec stp_M_PremiumPersonProductBalance @PersonsID,0,@decTotalBalance,-5,@i output

drop table #tblCoverage
drop table #tblPremiumPayment

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

