
CREATE    FUNCTION [stage].[DataIOParentDMTableID] (@ChildDMTableID int, @DefaultValue int = null)  

RETURNS int

BEGIN 
DECLARE @ParentDMTableID int

SET @ParentDMTableID	= CASE 
							-- ******* MATCH TO LOOP 2000 INS ***********
							WHEN @ChildDMTableID	IN (716, 										-- 2000 - REF Subscriber Number [Emp]
														718,										-- 2000 - REF Member Policy Number [Emp]
														720, 837, 838, 839, 840, 841, 842, 843,		-- 2000 - REF Member ID Number [Emp]
														722,										-- 2000 - REF Prior Coverage Months [Emp]
														724, 804, 805, 806, 808, 816, 817, 818, 
														819, 820, 821, 822, 823, 824, 825, 835,
														931, 										-- 2000 - DTP Member Level Dates [Emp]
														726											-- 2100A - NM1 - Member Name [Emp] 
														)
								THEN 714															-- 2000 INS [Emp]

							WHEN @ChildDMTableID	IN (717, 										-- 2000 - REF Subscriber Number [Dep]
														719,										-- 2000 - REF Member Policy Number [Dep]
														721, 844, 845, 846, 847, 848, 849, 850,		-- 2000 - REF Member ID Number [Dep]
														723,										-- 2000 - REF Prior Coverage Months [Dep]
														725, 807, 809, 826, 827, 828, 829, 830, 
														831, 832, 836, 932,							-- 2000 - DTP Member Level Dates [Dep]
														727											-- 2100A - NM1 - Member Name [Dep] 
														)
								THEN 715															-- 2000 INS [Dep]

							-- ******* MATCH TO LOOP 2100A NM1 ***********
							WHEN @ChildDMTableID	IN (728, 730, 732, 734, 736, 738, 740, 742, 746, 748, 750)			THEN 726	-- 2100A - NM1 - Member Name [Emp]
							WHEN @ChildDMTableID	IN (727, 729, 731, 733, 735, 737, 739, 741, 743, 747, 749, 751)		THEN 727	-- 2100A - NM1 - Member Name [Dep]

							-- ******* MATCH TO LOOP 2300 HD ***********
							WHEN @ChildDMTableID	IN (778, 780, 782, 784, 810, 812, 814)								THEN 776	-- HD 1st [Emp]
							WHEN @ChildDMTableID	IN (779, 781, 783, 785, 811, 813, 815) 								THEN 777	-- HD 1st [Dep]
							WHEN @ChildDMTableID	IN (861, 871, 881, 891, 901, 911, 921)								THEN 851	-- HD 2nd [Emp]
							WHEN @ChildDMTableID	IN (866, 876, 886, 896, 906, 916, 926)								THEN 856	-- HD 2nd [Dep]
							WHEN @ChildDMTableID	IN (862, 872, 882, 892, 902, 912, 922)								THEN 852	-- HD 3rd [Emp]
							WHEN @ChildDMTableID	IN (867, 877, 887, 897, 907, 917, 927) 								THEN 857	-- HD 3rd [Dep]
							WHEN @ChildDMTableID	IN (863, 873, 883, 893, 903, 913, 923) 								THEN 853	-- HD 4th [Emp]
							WHEN @ChildDMTableID	IN (868, 878, 888, 898, 908, 918, 928) 								THEN 858	-- HD 4th [Dep]
							WHEN @ChildDMTableID	IN (864, 874, 884, 894, 904, 914, 924) 								THEN 854	-- HD 5th [Emp]
							WHEN @ChildDMTableID	IN (869, 879, 889, 899, 909, 919, 929) 								THEN 859	-- HD 5th [Dep]
							WHEN @ChildDMTableID	IN (865, 875, 885, 895, 905, 915, 925) 								THEN 855	-- HD 6th [Emp]
							WHEN @ChildDMTableID	IN (870, 880, 890, 900, 910, 920, 930) 								THEN 860	-- HD 6th [Dep]
	
						END

SET @ParentDMTableID = IsNull(@ParentDMTableID, @DefaultValue)

RETURN @ParentDMTableID

END








GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



EXEC	dba.UDFStageToDbo 

GO